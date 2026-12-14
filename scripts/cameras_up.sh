#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/environment.sh"
set +u
source "$TASK5_ROS_SETUP"
set -u
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
"$ROOT/scripts/roscore_up.sh"
# A forced driver shutdown can leave a registration in the ROS Master.
# Probe the exact camera XML-RPC endpoints before deciding they are alive.
 /usr/bin/python3 - <<'PYTHON'
import errno
import os
import socket
from xmlrpc.client import ServerProxy

socket.setdefaulttimeout(2)
caller = "/cobot_camera_start_guard"
master = ServerProxy(os.environ.get("ROS_MASTER_URI", "http://localhost:11311"))
names = ("/camera_f/camera", "/camera_l/camera", "/camera_r/camera")
code, message, state = master.getSystemState(caller)
if code != 1:
    raise SystemExit(message)
registered = {node for group in state for _, nodes in group for node in nodes}
for name in names:
    if name not in registered:
        continue
    code, message, uri = master.lookupNode(caller, name)
    if code != 1:
        raise SystemExit(message)
    try:
        ServerProxy(uri).getPid(caller)
    except OSError as error:
        if error.errno != errno.ECONNREFUSED:
            raise SystemExit(f"无法确认相机节点 {name} 是否已停止：{error}")
        print(f"忽略已退出相机节点的残留注册：{name}")
    else:
        raise SystemExit(f"相机节点仍在运行：{name}。请先停止相机。")
PYTHON
export ROS_LOG_DIR="$COBOT_RUNTIME_ROOT/cameras/logs"
mkdir -p "$ROS_LOG_DIR"
mapfile -t camera_args < <(PYTHONPATH="$ROOT/src" /usr/bin/python3 -m cobot_control.wiring camera)
exec roslaunch "$COBOT_CAMERA_LAUNCH" "${camera_args[@]}"
