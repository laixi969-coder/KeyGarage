"""Sample only our foreground soak process. No family data or local paths in the CSV."""
import csv, sys, subprocess, time
from pathlib import Path
pid = str(int(sys.argv[1]))
report = Path(sys.argv[2])
def field(name):
    return subprocess.run(["/bin/ps","-p",pid,"-o",name+"="],text=True,capture_output=True).stdout.strip()
with report.open("w") as handle:
    rows = csv.writer(handle,lineterminator="\n")
    rows.writerow(["wall_time","rss_kib","cpu_pct","pressure_free_pct"])
    index = 0
    while "/Contents/MacOS/KeyGarage" in (cmd:=field("command")) and "soak.gd" in cmd:
        pct = ""
        if index % 12 == 0:
            status = subprocess.check_output(["/usr/bin/memory_pressure","-Q"],text=True)
            pct = status.strip().split()[-1].rstrip("%")
        rss, cpu = field("rss"), field("%cpu")
        if not cpu or not rss: break
        rows.writerow([time.strftime("%H:%M:%S"),rss,cpu,pct])
        handle.flush()
        index += 1
        time.sleep(5)
