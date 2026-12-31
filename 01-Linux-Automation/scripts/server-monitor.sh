
# -------- HTML SERVER REPORT --------

HTML_REPORT="$LOG_DIR/server-health-$TIMESTAMP.html"

# CPU Usage
CPU_IDLE1=$(awk '/^cpu / {print $5}' /proc/stat)
CPU_TOTAL1=$(awk '/^cpu / {s=0; for(i=2;i<=NF;i++) s+=$i; print s}')
sleep 1
CPU_IDLE2=$(awk '/^cpu / {print $5}' /proc/stat)
CPU_TOTAL2=$(awk '/^cpu / {s=0; for(i=2;i<=NF;i++) s+=$i; print s}')

CPU_USAGE=$(awk -v i1="$CPU_IDLE1" -v i2="$CPU_IDLE2" \
-v t1="$CPU_TOTAL1" -v t2="$CPU_TOTAL2" \
'BEGIN {if(t2>t1) printf "%.2f", (1-(i2-i1)/(t2-t1))*100; else print "0.00"}')

# RAM Usage
RAM_USAGE=$(free | awk '/^Mem:/ {printf "%.2f", $3/$2*100}')

# Disk Usage
DISK_USAGE=$(df -P / | awk 'NR==2 {print $5}')
DISK_VALUE=${DISK_USAGE%\%}

# Uptime
UPTIME=$(uptime -p)

# Load Average
LOAD_AVERAGE=$(awk '{print $1", "$2", "$3}' /proc/loadavg)

# Overall Status
STATUS=$(awk -v cpu="$CPU_USAGE" -v ram="$RAM_USAGE" -v disk="$DISK_VALUE" \
'BEGIN {if(cpu>=80 || ram>=80 || disk>=80) print "WARNING"; else print "HEALTHY"}')

if (( $(echo "$CPU_USAGE >= 80" | bc -l) )) ||
   (( $(echo "$RAM_USAGE >= 80" | bc -l) )) ||
   (( DISK_VALUE >= 80 )); then
    STATUS="WARNING"
    STATUS_COLOR="#dc3545"
else
    STATUS="HEALTHY"
    STATUS_COLOR="#198754"
fi

cat > "$HTML_REPORT" <<EOF
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<style>
body {
    margin: 0;
    padding: 25px;
    font-family: Arial, sans-serif;
    background: #eef2f7;
    color: #253247;
}
.report {
    max-width: 560px;
    margin: auto;
    background: #ffffff;
    border-radius: 12px;
    overflow: hidden;
    border: 1px solid #e2e8f0;
}
.header {
    background: #1e3a8a;
    color: #ffffff;
    padding: 24px;
    text-align: center;
}
.header h2 {
    margin: 0;
    font-size: 21px;
}
.header p {
    margin-bottom: 0;
    font-size: 13px;
    color: #dbeafe;
}
.main {
    padding: 24px;
}
.status {
    padding: 12px;
    text-align: center;
    border-radius: 7px;
    background: $STATUS_COLOR;
    color: white;
    font-weight: bold;
    margin-bottom: 22px;
}
h3 {
    font-size: 15px;
    color: #1e3a8a;
    margin-bottom: 12px;
}
table {
    width: 100%;
    border-collapse: collapse;
}
td {
    padding: 13px 10px;
    border-bottom: 1px solid #edf0f4;
    font-size: 14px;
}
td:first-child {
    color: #64748b;
}
td:last-child {
    text-align: right;
    font-weight: bold;
}
.alert {
    background: #f1f5f9;
    padding: 13px;
    border-radius: 7px;
    font-size: 13px;
    margin-top: 20px;
}
.footer {
    background: #f8fafc;
    padding: 16px;
    text-align: center;
    color: #64748b;
    font-size: 12px;
}
</style>
</head>

<body>
<div class="report">

<div class="header">
<h2>SERVER HEALTH MONITORING</h2>
<p>$HOSTNAME | $(date '+%d %B %Y, %H:%M UTC')</p>
</div>

<div class="main">

<div class="status">
SERVER STATUS: $STATUS
</div>

<h3>RESOURCE SUMMARY</h3>

<table>
<tr>
<td>CPU Utilization</td>
<td>$CPU_USAGE%</td>
</tr>
<tr>
<td>Memory Utilization</td>
<td>$RAM_USAGE%</td>
</tr>
<tr>
<td>Disk Utilization</td>
<td>$DISK_USAGE</td>
</tr>
<tr>
<td>Server Uptime</td>
<td>$UPTIME</td>
</tr>
<tr>
<td>System Load</td>
<td>$LOAD_AVERAGE</td>
</tr>
</table>

<div class="alert">
<strong>Health Summary</strong><br><br>
$(if [ "$STATUS" = "HEALTHY" ]; then
    echo "All monitored resources are operating within defined thresholds."
else
    echo "One or more monitored resources have crossed their configured thresholds. Please investigate."
fi)
</div>

</div>

<div class="footer">
Automated Linux Server Health Report<br>
</div>

</div>
</body>
</html>
EOF

# -------- SEND EMAIL --------

{
echo "To: harshadn145@gmail.com"
echo "From: harshadn9796@gmail.com"
echo "Subject: [$STATUS] Server Health Report - $HOSTNAME"
echo "MIME-Version: 1.0"
echo "Content-Type: text/html; charset=UTF-8"
echo
cat "$HTML_REPORT"
} | msmtp -t

echo "HTML report generated and email submitted."
