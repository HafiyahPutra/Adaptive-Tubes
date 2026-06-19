# ======================================================================
# Skrip AWK untuk Ekstraksi Parameter QoS
# ======================================================================

BEGIN {
    sent_pkts = 0;
    recv_pkts = 0;
    dropped_pkts = 0;
    total_delay = 0;
    total_bytes = 0;
    start_time = 1000000;
    stop_time = 0;
}

{
    event = $1;
    time = $2;
    node = $3;
    layer = $4;
    pkt_id = $12;
    pkt_type = $7;
    pkt_size = $8;

    # Rekam Waktu Pengiriman (Send)
    if (event == "s" && layer == "AGT" && pkt_type == "cbr") {
        sent_pkts++;
        send_time[pkt_id] = time;
        if (time < start_time) start_time = time;
    }

    # Rekam Waktu Penerimaan (Receive)
    if (event == "r" && layer == "AGT" && pkt_type == "cbr") {
        recv_pkts++;
        total_bytes += pkt_size;
        delay = time - send_time[pkt_id];
        total_delay += delay;
        if (time > stop_time) stop_time = time;
    }

    # Rekam Drop Packet (Drop)
    if (event == "D" && pkt_type == "cbr") {
        dropped_pkts++;
    }
}

END {
    # Perhitungan Metrik Matematika
    if (sent_pkts > 0) {
        PDR = (recv_pkts / sent_pkts) * 100;
        PLR = (dropped_pkts / sent_pkts) * 100;
    } else {
        PDR = 0;
        PLR = 0;
    }

    if (recv_pkts > 0) {
        Avg_Delay = total_delay / recv_pkts;
    } else {
        Avg_Delay = 0;
    }

    duration = stop_time - start_time;
    if (duration > 0) {
        Throughput = (total_bytes * 8) / duration / 1000; # dalam Kbps
    } else {
        Throughput = 0;
    }

    # Output hanya berupa angka yang dipisahkan koma agar mudah masuk ke CSV
    printf "%.2f,%.2f,%.4f,%.2f\n", PDR, Throughput, Avg_Delay, PLR;
}