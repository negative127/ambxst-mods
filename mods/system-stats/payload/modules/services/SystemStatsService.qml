pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.modules.services

Singleton {
    id: root

    readonly property string modId: "negative.system-stats"

    // ── Exported stats ──────────────────────────────────────────────────
    property real cpuUsage: 0
    property real ramUsage: 0
    property real swapUsage: 0
    property real ramUsedGB: 0
    property real ramTotalGB: 0
    property real swapUsedGB: 0
    property real swapTotalGB: 0

    // ── Settings ────────────────────────────────────────────────────────
    property bool showCpu: true
    property bool showRam: true
    property bool showSwap: true
    property bool showValues: true
    property string colorStyle: "wallpaper"
    property string statsOrder: "cpu,swap,ram"
    property string customOrder: "cpu,swap,ram"
    property int updateInterval: 2000

    // ── Computed visible list (respects order, deduplication, and toggles)
    readonly property var visibleStats: {
        let orderStr = (statsOrder === "custom" ? customOrder : statsOrder) || "cpu,swap,ram";
        let parts = orderStr.split(",").map(s => s.trim().toLowerCase());
        let result = [];
        let seen = {};
        for (let i = 0; i < parts.length; i++) {
            let stat = parts[i];
            if (seen[stat]) continue;
            if (stat === "cpu" && showCpu) {
                result.push("cpu");
                seen[stat] = true;
            } else if (stat === "ram" && showRam) {
                result.push("ram");
                seen[stat] = true;
            } else if (stat === "swap" && showSwap) {
                result.push("swap");
                seen[stat] = true;
            }
        }
        return result;
    }
    readonly property bool hasVisibleStats: visibleStats.length > 0

    // ── Internal: previous /proc/stat values for delta CPU calc ─────────
    property real _prevTotal: 0
    property real _prevIdle: 0

    // ── /proc/stat → CPU usage ──────────────────────────────────────────
    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            let lines = text().split("\n");
            for (let i = 0; i < lines.length; i++) {
                let l = lines[i].trim();
                if (!l.startsWith("cpu ")) continue;
                let parts = l.split(/\s+/).slice(1);
                let nums = parts.map(x => parseInt(x) || 0);
                let sum = 0;
                for (let j = 0; j < nums.length; j++) sum += nums[j];
                let idle = (nums[3] || 0) + (nums[4] || 0);
                if (root._prevTotal > 0) {
                    let dT = sum - root._prevTotal;
                    let dI = idle - root._prevIdle;
                    if (dT > 0)
                        root.cpuUsage = Math.max(0, Math.min(100, (dT - dI) / dT * 100));
                }
                root._prevTotal = sum;
                root._prevIdle  = idle;
                break;
            }
        }
    }

    // ── /proc/meminfo → RAM + Swap ──────────────────────────────────────
    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            let lines = text().split("\n");
            let memTotal = 0, memAvail = 0, swTotal = 0, swFree = 0;
            for (let i = 0; i < lines.length; i++) {
                let l = lines[i];
                if      (l.startsWith("MemTotal:"))     memTotal = parseInt(l.replace(/[^0-9]/g, "")) || 0;
                else if (l.startsWith("MemAvailable:")) memAvail = parseInt(l.replace(/[^0-9]/g, "")) || 0;
                else if (l.startsWith("SwapTotal:"))    swTotal  = parseInt(l.replace(/[^0-9]/g, "")) || 0;
                else if (l.startsWith("SwapFree:"))     swFree   = parseInt(l.replace(/[^0-9]/g, "")) || 0;
            }
            if (memTotal > 0) {
                let used = memTotal - memAvail;
                root.ramUsage   = (used / memTotal) * 100;
                root.ramUsedGB  = used / 1048576;
                root.ramTotalGB = memTotal / 1048576;
            }
            if (swTotal > 0) {
                let swUsed = swTotal - swFree;
                root.swapUsage   = (swUsed / swTotal) * 100;
                root.swapUsedGB  = swUsed / 1048576;
                root.swapTotalGB = swTotal / 1048576;
            } else {
                root.swapUsage   = 0;
                root.swapUsedGB  = 0;
                root.swapTotalGB = 0;
            }
        }
    }

    // ── Startup second sample to get instant CPU delta ──────────────────
    Timer {
        id: startupTimer
        interval: 150
        repeat: false
        running: true
        onTriggered: {
            statFile.reload();
            memFile.reload();
        }
    }

    // ── Recurring poll timer ────────────────────────────────────────────
    Timer {
        interval: root.updateInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            statFile.reload();
            memFile.reload();
        }
    }

    // ── Settings integration ────────────────────────────────────────────
    function applySetting(key, value) {
        switch (key) {
        case "showCpu":        root.showCpu        = Boolean(value); break;
        case "showRam":        root.showRam        = Boolean(value); break;
        case "showSwap":       root.showSwap       = Boolean(value); break;
        case "showValues":     root.showValues     = Boolean(value); break;
        case "colorStyle":     root.colorStyle     = String(value); break;
        case "statsOrder":     root.statsOrder     = String(value); break;
        case "customOrder":    root.customOrder    = String(value); break;
        case "updateInterval": root.updateInterval = Math.max(500, Math.min(10000, parseInt(value) || 2000)); break;
        }
    }

    function applySettings(values) {
        if (!values) return;
        for (let k in values) root.applySetting(k, values[k]);
    }

    Component.onCompleted: {
        if (typeof ModsService !== "undefined" && typeof ModsService.getSettings === "function") {
            ModsService.getSettings(root.modId, (settings, error) => {
                if (!error && settings && settings.values)
                    root.applySettings(settings.values);
            });
        }
    }

    Connections {
        target: (typeof ModsService !== "undefined") ? ModsService : null
        function onSettingChanged(id, key, value) {
            if (id === root.modId) root.applySetting(key, value);
        }
    }
}
