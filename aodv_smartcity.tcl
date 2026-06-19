# ======================================================================
# Skrip TCL Simulasi AODV Smart City
# Menerima argumen dari Bash untuk variasi parameter
# ======================================================================

# Mengambil parameter dari argumen command-line
set val(nn)         [lindex $argv 0] ;# Jumlah Node
set val(area_size)  [lindex $argv 1] ;# Ukuran Area (X dan Y)
set val(ifqlen)     [lindex $argv 2] ;# Panjang Antrean (Queue Length)
set val(pkt_size)   [lindex $argv 3] ;# Ukuran Paket
set val(interval)   [lindex $argv 4] ;# Interval Trafik

# Parameter tetap
set val(chan)       Channel/WirelessChannel
set val(prop)       Propagation/TwoRayGround
set val(netif)      Phy/WirelessPhy
set val(mac)        Mac/802_11
set val(ifq)        Queue/DropTail/PriQueue
set val(ll)         LL
set val(ant)        Antenna/OmniAntenna
set val(rp)         AODV
set val(sim_time)   100.0 ;# Waktu simulasi 100 detik

# Inisialisasi Simulator
set ns [new Simulator]
set tracefile [open trace_smartcity.tr w]
$ns trace-all $tracefile
set namfile [open nam_smartcity.nam w]
$ns namtrace-all-wireless $namfile $val(area_size) $val(area_size)

# Setup Topologi
set topo [new Topography]
$topo load_flatgrid $val(area_size) $val(area_size)
create-god $val(nn)

# Konfigurasi Node
$ns node-config -adhocRouting $val(rp) \
                -llType $val(ll) \
                -macType $val(mac) \
                -ifqType $val(ifq) \
                -ifqLen $val(ifqlen) \
                -antType $val(ant) \
                -propType $val(prop) \
                -phyType $val(netif) \
                -channel [new $val(chan)] \
                -topoInstance $topo \
                -agentTrace ON \
                -routerTrace ON \
                -macTrace ON \
                -movementTrace OFF

# Membuat Node dan menempatkannya secara acak (Random Waypoint Static untuk IoT)
for {set i 0} {$i < $val(nn)} {incr i} {
    set node_($i) [$ns node]
    $node_($i) set X_ [expr rand() * $val(area_size)]
    $node_($i) set Y_ [expr rand() * $val(area_size)]
    $node_($i) set Z_ 0.0
}

# Membuat Trafik CBR (UDP) antar node secara terdistribusi ke node Sink (Node 0)
set sink_node 0
for {set i 1} {$i < $val(nn)} {incr i 5} { 
    # Melompat tiap 5 node agar tidak semua node jadi source (mencegah lag ekstrem)
    set udp_($i) [new Agent/UDP]
    $ns attach-agent $node_($i) $udp_($i)
    set null_($i) [new Agent/Null]
    $ns attach-agent $node_($sink_node) $null_($i)
    $ns connect $udp_($i) $null_($i)

    set cbr_($i) [new Application/Traffic/CBR]
    $cbr_($i) attach-agent $udp_($i)
    $cbr_($i) set packetSize_ $val(pkt_size)
    $cbr_($i) set interval_ $val(interval)
    
    $ns at 1.0 "$cbr_($i) start"
    $ns at [expr $val(sim_time) - 1.0] "$cbr_($i) stop"
}

# Prosedur Selesai
proc finish {} {
    global ns tracefile namfile
    $ns flush-trace
    close $tracefile
    close $namfile
    exit 0
}

for {set i 0} {$i < $val(nn)} {incr i} {
    $ns initial_node_pos $node_($i) 20
    $ns at $val(sim_time) "$node_($i) reset"
}

$ns at $val(sim_time) "finish"
$ns run