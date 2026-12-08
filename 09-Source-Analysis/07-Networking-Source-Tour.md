---
title: Networking Source Tour
tags: [source, net, skb, napi, socket]
status: evergreen
---

# 🌐 Networking Source Tour — 7.3.8

> [!abstract] Trace
> `socket()` → `struct socket`/`sock`, then a received packet: NIC → NAPI → `netif_receive_skb()` → protocol → socket queue.

All line numbers from Linux 7.3.8.

---

## 1. Socket creation

`net/socket.c:1813`:

```c
int __sys_socket(int family, int type, int protocol)
{
    struct socket *sock;
    int retval;

    retval = sock_create(family, type, protocol, &sock);
    if (retval < 0)
        return retval;

    return sock_map_fd(sock, ...);
}
```

`SYSCALL_DEFINE3(socket, ...)` at `net/socket.c:1830` is the syscall wrapper.

Objects:

| Object | Represents |
|---|---|
| `struct socket` | socket API (type, state, ops) |
| `struct sock` | protocol endpoint |
| `struct proto` | protocol methods |
| `struct proto_ops` | socket-level ops |

`file->private_data` points to the socket; `sock->ops` dispatches (`inet_stream_ops`, `inet_dgram_ops`).

---

## 2. `sk_buff`

`include/linux/skbuff.h:887`:

```c
struct sk_buff {
    union {
        struct {
            struct sk_buff *next;
            struct sk_buff *prev;
            union {
                struct net_device *dev;
                unsigned long dev_scratch;
            };
        };
        struct rb_node rbnode;
        struct list_head list;
    };
    struct sock *sk;
    ktime_t tstamp;
    char cb[48] __aligned(8);
    unsigned int len, data_len;
    __u16 mac_len, hdr_len;
    __u16 queue_mapping;
    __u8 cloned:1, ip_summed:2, ...;
    __be16 protocol;
    sk_buff_data_t transport_header, network_header, mac_header;
    unsigned char *head, *data, *tail, *end;
    /* ... */
};
```

- `head`/`end` bound the buffer.
- `data`/`tail` bound the current packet.
- `push`/`pull` move headers without copying.
- `skb_clone` shares data with refcounts.

---

## 3. Receive path

```
NIC IRQ
  → driver handler
    → napi_schedule()
      → NET_RX_SOFTIRQ
        → napi_poll()                 net/core/dev.c:7948
          → netif_receive_skb()       net/core/dev.c:6597
            → netif_receive_skb_core() net/core/dev.c:6365
              → ptype->func (ip_rcv)
                → netfilter PREROUTING
                → ip_rcv_finish → routing
                → tcp_v4_rcv / udp_rcv
                  → sk_receive_queue
                    → sk_data_ready → wake process
```

NAPI registration: `netif_napi_add_weight_locked()` (`net/core/dev.c:7717`).

Budget: `netdev_budget` (default 300 packets per poll), `netdev_budget_usecs`.

---

## 4. Transmit path

```
send()
  → tcp_sendmsg
    → ip_queue_xmit
      → dev_queue_xmit
        → qdisc enqueue
          → ndo_start_xmit
            → DMA
              → completion IRQ
                → free skb
```

`dev_queue_xmit()` selects the qdisc and calls the driver's `ndo_start_xmit`.

---

## 5. NAPI

```c
napi_poll(struct napi_struct *n, struct list_head *repoll)
{
    /* call n->poll with budget */
    work = n->poll(n, weight);
    if (work < weight) {
        napi_complete_done(n, work);
        /* re-enable IRQs */
    } else {
        /* reschedule */
    }
}
```

Why: interrupts per packet are expensive. NAPI switches to polling under load.

---

## 6. Netfilter

Hooks in `include/uapi/linux/netfilter.h`:

```
NF_INET_PRE_ROUTING
NF_INET_LOCAL_IN
NF_INET_FORWARD
NF_INET_LOCAL_OUT
NF_INET_POST_ROUTING
```

`nf_hook()` calls registered `nf_hook_ops`. nftables/iptables/conntrack register here.

---

## 7. Sockets and queues

- `struct sock` has `sk_receive_queue` (`sk_buff_head`).
- `sk_data_ready()` wakes waiters (`sk_sleep`).
- `tcp_recvmsg` copies from the queue to user space.
- Backpressure: `sk_rcvbuf`, `sk_sndbuf`, `tcp_window`.

---

## 8. Netlink

```c
socket(AF_NETLINK, SOCK_RAW, NETLINK_ROUTE)
```

- `struct nlmsghdr` + payload.
- `netlink_unicast` / `netlink_broadcast`.
- Used by `ip`, `ss`, `nft`, `udev`.

Kernel: `net/netlink/`.

---

## 9. XDP and tc BPF

- XDP runs in the driver's RX path (`ndo_bpf`), before `sk_buff` allocation.
- `XDP_PASS`, `XDP_DROP`, `XDP_TX`, `XDP_REDIRECT`.
- tc BPF runs at qdisc ingress/egress with `__sk_buff`.

```bash
ip link set dev eth0 xdp obj prog.o sec xdp
tc filter add dev eth0 ingress bpf da obj prog.o sec classifier
```

---

## 10. Verify

```bash
ss -ti
tcpdump -i any -n
cat /proc/net/softnet_stat
ethtool -S eth0
bpftrace -e 'kprobe:netif_receive_skb { @[comm]=count(); }'
```

---

## 11. What to notice

1. **`sk_buff` is the packet**: one allocation, many headers.
2. **NAPI** trades interrupts for polling under load.
3. **qdisc** is where policy (shaping, delay, fairness) lives.
4. **netfilter** hooks are the firewall/ NAT interface.
5. **XDP** is the earliest, fastest hook.
6. **Netlink** is the control plane, sockets are the data plane.

---

Next: [[08-Driver-Model-Tour]] · Back: [[Source-Analysis-MOC]]
