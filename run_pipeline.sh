#!/bin/bash
# ======================================================================
# Bash Script Pembangkit 540 Skenario Dataset Smart City AODV
# ======================================================================

# Matriks Parameter (5x3x3x3x4 = 540 Kombinasi)
NODES=(50 100 150 200 250)         # 5 Variasi Densitas Node
AREAS=(500 1000 1500)              # 3 Variasi Ukuran Area Geografis
QUEUES=(50 100 200)                # 3 Variasi Panjang Antrean
PKT_SIZES=(512 1024 2048)          # 3 Variasi Ukuran Payload Paket
INTERVALS=(0.01 0.05 0.1 0.2)      # 4 Variasi Kerapatan Injeksi Trafik

# Siapkan File CSV dengan Header
OUTPUT_FILE="dataset_smartcity_aodv.csv"
echo "Nodes,Area,Queue,PacketSize,Interval,PDR,Throughput_Kbps,Delay_Sec,PLR,Label" > $OUTPUT_FILE

count=1
total=540

echo "Memulai otomatisasi eksekusi $total skenario simulasi..."

for nn in "${NODES[@]}"; do
  for area in "${AREAS[@]}"; do
    for qlen in "${QUEUES[@]}"; do
      for psize in "${PKT_SIZES[@]}"; do
        for inter in "${INTERVALS[@]}"; do
          
          echo -ne "Mengeksekusi skenario $count dari $total...\r"
          
          # 1. Jalankan NS-2 TCL dengan parameter dinamis
          ns aodv_smartcity.tcl $nn $area $qlen $psize $inter
          
          # 2. Jalankan AWK untuk ekstraksi fitur dari tracefile
          QOS_RESULT=$(awk -f extract_qos.awk trace_smartcity.tr)
          
          # Parsing hasil keluaran AWK (Pisahkan menggunakan koma)
          IFS=',' read -r PDR THRO DELAY PLR <<< "$QOS_RESULT"
          
          # 3. Formulasi Pelabelan (Labeling Berbasis Ambang Batas ITU-T)
          # Menggunakan syntax bc (Basic Calculator) di Linux untuk operasi float
          LABEL="Normal"
          is_congested=$(echo "$PDR < 90.0 || $DELAY > 0.1" | bc -l)
          
          if [ "$is_congested" -eq 1 ]; then
              LABEL="Congested"
          fi
          
          # 4. Tulis (Append) ke CSV
          echo "$nn,$area,$qlen,$psize,$inter,$PDR,$THRO,$DELAY,$PLR,$LABEL" >> $OUTPUT_FILE
          
          count=$((count + 1))
          
          # Membersihkan trace mentah untuk menghemat storage hardisk
          rm -f trace_smartcity.tr nam_smartcity.nam

        done
      done
    done
  done
done

echo -e "\nSimulasi selesai. Dataset berhasil disimpan di: $OUTPUT_FILE"