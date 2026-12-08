---
title: Networking Stack
tags: [kernel, net, sockets, skb, napi]
status: evergreen
---

# 🌐 Networking Stack

> [!abstract] The one idea
> A packet travels **socket → protocol → device → wire** (and back). The kernel represents packets as `sk_buff`, moves them through per-protocol layers, and uses NAPI to batch interrupts.

---

## 1. The layers

```mermaid
flowchart TD
    A[Application] --> B[Socket API]
    B --> C[TCP/UDP]
    C --> D[IP]
    D --> E[Netfilter / routing]
    E --> F[Netdevice / qdisc]
    F --> G[Driver]
    G --> H[Wire]
    H --> G --> F --> E --> D --> C --> B
```

| Layer | Kernel |
|---|---|
| Socket | `net/socket.c`, `struct socket` |
| Transport | `net/ipv4/tcp*.c`, `udp.c` |
| Network | `net/ipv4/`, `net/ipv6/` |
| Netfilter | `net/netfilter/` |
| Routing | `net/ipv4/fib*`, `net/ipv6/route.c` |
| Device | `net/core/dev.c`, `struct net_device` |
| Driver | `drivers/net/` |

---

## 2. Sockets

```c
int s = socket(AF_INET, SOCK_STREAM, 0);       /* net/socket.c:1813 __sys_socket */
bind(s, ...);
listen(s, 128);
int c = accept(s, ...);
read(c, buf, n);
```

| Object | Represents |
|---|---|
| `struct socket` | socket API object (type, state, ops) |
| `struct sock` | protocol-level socket (TCP/UDP) |
| `struct proto` | protocol operations |
| `struct socket_alloc` | inode + socket |

`file->private_data` points to the socket; `sock->ops` dispatches to `inet_stream_ops`, etc.

---

## 3. `sk_buff`

`include/linux/skbuff.h:887`. A packet with headroom, data, tailroom, and metadata:

```c
struct sk_buff {
    union {
        struct {
            struct sk_buff *next, *prev;
            union { struct net_device *dev; unsigned long dev_scratch; };
        };
        struct rb_node rbnode;
        struct list_head list;
    };
    struct sock *sk;
    ktime_t tstamp;
    char cb[48] __aligned(8);       /* control buffer */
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

- `head`/`end` bound the buffer; `data`/`tail` the current packet.
- `push`/`pull` adjust headers without copying.
- `clone` shares data (COW via refcount).
- `skb_shared_info` at `end` holds frags and GSO info.

---

## 4. Receive path

```
NIC IRQ → driver → napi_schedule()
  → NET_RX softirq → napi_poll()
    → netif_receive_skb()
      → protocol handler (ip_rcv)
        → netfilter PREROUTING
        → routing
        → tcp_v4_rcv / udp_rcv
          → socket receive queue
            → wake up process
```

**NAPI** batches packets: the driver disables IRQs and polls a budget (`netdev_budget`, default 300), reducing interrupt overhead.

---

## 5. Transmit path

```
send() → tcp_sendmsg → IP → qdisc enqueue → driver xmit
  → DMA to NIC → completion IRQ → free skb
```

**qdisc** (queueing discipline) schedules packets: `fq_codel` (default), `hfsc`, `htb`, `netem`, `pfifo_fast`.

```bash
tc qdisc show dev eth0
tc qdisc add dev eth0 root netem delay 100ms
```

`SO_PRIORITY`, DSCP, and `skb->priority` influence queueing.

---

## 6. Netfilter

Hooks:

| Hook | When |
|---|---|
| `NF_INET_PRE_ROUTING` | before routing |
| `NF_INET_LOCAL_IN` | to local host |
| `NF_INET_FORWARD` | forwarded |
| `NF_INET_LOCAL_OUT` | from local host |
| `NF_INET_POST_ROUTING` | before device |

Tools: `iptables`/`nftables` (filter/NAT/mangle), `conntrack`, `NFQUEUE`.

```bash
nft list ruleset
conntrack -L
```

---

## 7. Routing

- **FIB** (Forwarding Information Base) — longest-prefix match.
- Policy routing (`ip rule`), multiple tables.
- ARP/NDP for L2 resolution.
- `ip route`, `ip rule`, `ip neigh`.

```bash
ip route show table all
ip rule show
```

---

## 8. TCP and congestion control

- Three-way handshake, sequence numbers, ACKs.
- Sliding window, SACK, fast retransmit.
- Congestion control: `cubic` (default), `bbr`, `reno`.
- `setsockopt(TCP_CONGESTION)`, `/proc/sys/net/ipv4/tcp_congestion_control`.
- `tcp_info` via `getsockopt`.

```bash
ss -ti
sysctl net.ipv4.tcp_congestion_control
```

---

## 9. Netlink

Kernel↔user messaging:

```c
int fd = socket(AF_NETLINK, SOCK_RAW, NETLINK_ROUTE);
struct nlmsghdr *nlh = ...;
send(fd, nlh, nlh->nlmsg_len, 0);
recv(fd, buf, sizeof buf, 0);
```

Used by `ip`, `ss`, `nft`, `udev`, WireGuard, and many drivers. `libnl` wraps it.

---

## 10. eBPF and XDP

- **XDP** runs BPF at the driver's receive path, before `sk_buff` allocation. Can drop/redirect/pass.
- **tc BPF** runs at qdisc ingress/egress.
- **kprobes/tracepoints** observe the stack.
- **sockmap**, **sockops**, **fou** for acceleration.

```bash
ip link set dev eth0 xdp obj prog.o sec xdp
bpftrace -e 'kprobe:tcp_v4_rcv { @[comm] = count(); }'
```

See [[17-Tracing-Perf-and-eBPF]].

---

## 11. Performance knobs

| Knob | Effect |
|---|---|
| `net.core.rmem_max`, `wmem_max` | socket buffers |
| `net.core.netdev_max_backlog` | RX queue |
| `net.ipv4.tcp_congestion_control` | CC algorithm |
| `net.core.somaxconn` | listen backlog |
| `RPS`/`RFS`/`XPS` | CPU affinity for RX/TX |
| `SO_BUSY_POLL` | low-latency polling |
| `io_uring` + `sendmsg` | zero-syscall I/O |

```bash
ethtool -l eth0
cat /proc/net/softnet_stat
```

---

## 12. Exercises

1. Trace a TCP connection with `ss -ti` and `tcpdump`.
2. Write a TCP echo server and client.
3. Add a `netem` delay and observe.
4. Use `bpftrace` to count packets per process.
5. Read `napi_poll` and `netif_receive_skb`.
6. Write an XDP program that drops UDP.

---

Next: [[15-IPC-Namespaces-and-Cgroups]] · Back: [[Kernel-MOC]]
