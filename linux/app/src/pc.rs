// The PC check: what this computer has, read from the kernel's own files (and from
// vulkaninfo or nvidia-smi where those are installed), and what victory-proton's check says of
// the start. Only read: nothing is changed, and no setting is made.

use std::fs;
use std::path::Path;
use std::process::Command;

#[derive(Clone, Debug, Default)]
pub struct Card {
    pub name: String,
    pub driver: String,
    pub driver_version: String,
    pub vram_mb: u64,
    pub bar_mb: u64,
    /// The PCI address (0000:03:00.0), and the vendor's and the device's PCI ids (hex, 4 signs).
    pub slot: String,
    pub vendor: String,
    pub device: String,
    /// One that shares the PC's memory (built into the processor), where that can be told.
    pub integrated: bool,
    /// Its name as Vulkan gives it (from vulkaninfo; '' where that is not installed).
    pub vk_name: String,
}
impl Card {
    /// The maker as the forks' start scripts name it (their card profiles).
    pub fn kind(&self) -> &'static str {
        match self.vendor.as_str() {
            "10de" => "nvidia",
            "1002" | "1022" => "amd",
            "8086" => "arc",
            _ => "",
        }
    }
    pub fn label(&self) -> String {
        if !self.vk_name.is_empty() { self.vk_name.clone() } else { self.name.clone() }
    }
}

#[derive(Clone, Debug, Default)]
pub struct Facts {
    pub system: String,
    pub kernel: String,
    pub cpu: String,
    pub cores: usize,
    pub ram_gb: f64,
    pub cards: Vec<Card>,
    pub vulkan: Vec<String>,
    pub max_map: String,
    pub fd_hard: String,
    pub wsl: bool,
}

impl Facts {
    /// The card the start scripts would take by themselves (as on Windows: the one with the most
    /// memory of its own; one built into the processor only where there is no other), or the
    /// one chosen (by its PCI address).
    pub fn card_for(&self, chosen: &str) -> Option<&Card> {
        if !chosen.is_empty() {
            if let Some(c) = self.cards.iter().find(|c| c.slot == chosen) {
                return Some(c);
            }
        }
        self.cards.iter().max_by_key(|c| (!c.integrated, c.vram_mb))
    }
}

fn read(p: &str) -> String {
    fs::read_to_string(p).unwrap_or_default()
}
fn run(cmd: &str, args: &[&str]) -> Option<String> {
    let out = Command::new(cmd).args(args).output().ok()?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).into_owned())
}

/// A Vulkan device as vulkaninfo describes it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct VkDevice {
    pub name: String,
    pub kind: String,
    pub vendor: String,
    pub device: String,
    pub driver: String,
    pub local_mb: u64,
}

/// vulkaninfo's whole output: each GPU's name, type, PCI ids, driver and the largest memory
/// heap of its own.
pub fn parse_vulkaninfo(text: &str) -> Vec<VkDevice> {
    let mut out: Vec<VkDevice> = Vec::new();
    let mut cur: Option<VkDevice> = None;
    let mut heap: u64 = 0;
    let val = |l: &str| l.split_once('=').map(|x| x.1.trim().to_string()).unwrap_or_default();
    for raw in text.lines() {
        let l = raw.trim();
        if l.starts_with("GPU") && l.ends_with(':') && l[3..l.len() - 1].chars().all(|c| c.is_ascii_digit()) && !l[3..l.len() - 1].is_empty() {
            if let Some(d) = cur.take() {
                out.push(d);
            }
            cur = Some(VkDevice::default());
            continue;
        }
        let Some(d) = cur.as_mut() else { continue };
        if l.starts_with("deviceName") && d.name.is_empty() {
            d.name = val(l);
        } else if l.starts_with("deviceType") && d.kind.is_empty() {
            d.kind = val(l).replace("PHYSICAL_DEVICE_TYPE_", "").to_lowercase();
        } else if l.starts_with("vendorID") && d.vendor.is_empty() {
            d.vendor = hex4(&val(l));
        } else if l.starts_with("deviceID") && d.device.is_empty() {
            d.device = hex4(&val(l));
        } else if l.starts_with("driverInfo") && d.driver.is_empty() {
            d.driver = val(l);
        } else if l.starts_with("size") && l.contains('=') {
            heap = val(l).split_whitespace().next().and_then(|n| n.parse::<u64>().ok()).unwrap_or(0);
        } else if l.contains("MEMORY_HEAP_DEVICE_LOCAL_BIT") {
            d.local_mb = d.local_mb.max(heap / 1048576);
        }
    }
    if let Some(d) = cur {
        out.push(d);
    }
    out
}
fn hex4(s: &str) -> String {
    let t = s.trim().trim_start_matches("0x");
    u32::from_str_radix(t, 16).map(|n| format!("{:04x}", n)).unwrap_or_default()
}

/// Whether the processor has AVX2, by the flags the kernel names in /proc/cpuinfo; None where
/// that says nothing of it (another kind of processor, or the file not read).
pub fn has_avx2() -> Option<bool> {
    avx2_in(&read("/proc/cpuinfo"))
}
fn avx2_in(cpuinfo: &str) -> Option<bool> {
    let flags = cpuinfo.lines().find(|l| l.starts_with("flags"))?.split_once(':')?.1;
    Some(flags.split_whitespace().any(|f| f == "avx2"))
}

pub fn gather() -> Facts {
    let mut f = Facts::default();
    let os = read("/etc/os-release");
    f.system = os.lines().find_map(|l| l.strip_prefix("PRETTY_NAME=")).unwrap_or("Linux").trim_matches('"').to_string();
    f.kernel = read("/proc/sys/kernel/osrelease").trim().to_string();
    f.wsl = f.kernel.to_lowercase().contains("microsoft");
    let cpu = read("/proc/cpuinfo");
    f.cpu = cpu.lines().find_map(|l| l.strip_prefix("model name").and_then(|r| r.split_once(':')).map(|x| x.1.trim().to_string())).unwrap_or_default();
    f.cores = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(1);
    let mem = read("/proc/meminfo");
    f.ram_gb = mem.lines().find_map(|l| l.strip_prefix("MemTotal:")).and_then(|r| r.trim().trim_end_matches("kB").trim().parse::<f64>().ok()).unwrap_or(0.0) / 1048576.0;
    f.max_map = read("/proc/sys/vm/max_map_count").trim().to_string();
    let mut lim: libc::rlimit = libc::rlimit { rlim_cur: 0, rlim_max: 0 };
    if unsafe { libc::getrlimit(libc::RLIMIT_NOFILE, &mut lim) } == 0 {
        f.fd_hard = if lim.rlim_max == libc::RLIM_INFINITY { "unlimited".into() } else { lim.rlim_max.to_string() };
    }
    let nvidia_version = read("/proc/driver/nvidia/version")
        .lines()
        .find(|l| l.contains("Kernel Module"))
        .and_then(|l| l.split_whitespace().find(|w| w.chars().next().map(|c| c.is_ascii_digit()).unwrap_or(false) && w.contains('.')))
        .unwrap_or("")
        .to_string();
    let smi = run("nvidia-smi", &["--query-gpu=pci.bus_id,memory.total", "--format=csv,noheader,nounits"]).unwrap_or_default();
    let vk = run("vulkaninfo", &[]).map(|t| parse_vulkaninfo(&t)).unwrap_or_default();
    if let Ok(rd) = fs::read_dir("/sys/class/drm") {
        let mut seen = Vec::new();
        let mut names: Vec<_> = rd.flatten().collect();
        names.sort_by_key(|e| e.file_name());
        for e in names {
            let n = e.file_name().to_string_lossy().into_owned();
            if !n.starts_with("card") || n.contains('-') {
                continue;
            }
            let dev = e.path().join("device");
            let Ok(real) = fs::canonicalize(&dev) else { continue };
            if seen.contains(&real) || !read(&format!("{}/class", real.display())).starts_with("0x03") {
                continue;
            }
            seen.push(real.clone());
            let at = |f: &str| read(&format!("{}/{}", real.display(), f)).trim().to_string();
            let driver = fs::canonicalize(dev.join("driver")).ok().and_then(|p| p.file_name().map(|s| s.to_string_lossy().into_owned())).unwrap_or_default();
            let slot = real.file_name().map(|s| s.to_string_lossy().into_owned()).unwrap_or_default();
            let mut c = Card { driver: driver.clone(), slot: slot.clone(), vendor: hex4(&at("vendor")), device: hex4(&at("device")), ..Default::default() };
            c.name = run("lspci", &["-s", &slot]).map(|s| s.split_once(": ").map(|x| x.1.trim().to_string()).unwrap_or(s)).filter(|s| !s.trim().is_empty()).unwrap_or_else(|| format!("{}:{}", c.vendor, c.device));
            // The card's own memory: amdgpu says it; xe in newer kernels; nvidia-smi for NVIDIA;
            // else Vulkan's largest heap of the card's own.
            c.vram_mb = at("mem_info_vram_total").parse::<u64>().map(|b| b / 1048576).unwrap_or(0);
            for f in ["tile0/physical_vram_size_bytes", "tile0/vram0/physical_vram_size_bytes"] {
                if c.vram_mb == 0 {
                    c.vram_mb = at(f).parse::<u64>().map(|b| b / 1048576).unwrap_or(0);
                }
            }
            if driver == "nvidia" {
                c.driver_version = nvidia_version.clone();
                for l in smi.lines() {
                    if let Some((bus, mb)) = l.split_once(',') {
                        if bus.trim().to_lowercase().ends_with(&slot.to_lowercase()[slot.len().saturating_sub(7)..]) {
                            c.vram_mb = mb.trim().parse().unwrap_or(c.vram_mb);
                        }
                    }
                }
            }
            let v = vk.iter().find(|d| d.vendor == c.vendor && d.device == c.device);
            if let Some(v) = v {
                c.vk_name = v.name.clone();
                c.integrated = v.kind.contains("integrated");
                if c.vram_mb == 0 && !c.integrated {
                    c.vram_mb = v.local_mb;
                }
                if c.driver_version.is_empty() {
                    c.driver_version = v.driver.clone();
                }
            } else {
                // (Without vulkaninfo: one on the processor's own bus, or an AMD one with less
                // than 4 GB of its own, is taken as built in.)
                c.integrated = slot.split(':').nth(1) == Some("00") || (c.kind() == "amd" && c.vram_mb > 0 && c.vram_mb < 4096);
            }
            c.bar_mb = largest_bar(&real);
            f.cards.push(c);
        }
    }
    for d in &vk {
        f.vulkan.push(format!("{} · {} · {}", d.name, d.driver, d.kind));
    }
    f
}

/// The largest memory window the card has given the processor (resource file: start end flags
/// per line), in MB.
fn largest_bar(dev: &Path) -> u64 {
    read(&format!("{}/resource", dev.display()))
        .lines()
        .filter_map(|l| {
            let v: Vec<u64> = l.split_whitespace().filter_map(|x| u64::from_str_radix(x.trim_start_matches("0x"), 16).ok()).collect();
            (v.len() == 3 && v[1] > v[0] && v[2] & 0x200 != 0).then(|| (v[1] - v[0] + 1) / 1048576)
        })
        .max()
        .unwrap_or(0)
}

/// Resizable BAR, where Linux can tell: on where the largest window is at least half the
/// card's memory or 8 GB, off where it is 256 MB or less; else not known.
pub fn rebar(c: &Card) -> Option<bool> {
    if c.bar_mb == 0 {
        return None;
    }
    if (c.vram_mb > 0 && c.bar_mb * 2 >= c.vram_mb) || c.bar_mb >= 8192 {
        return Some(true);
    }
    if c.bar_mb <= 256 {
        return Some(false);
    }
    None
}

/// The variables that make the game take the card chosen, for Mesa's device selection (which
/// puts that card first and, with "!", alone in Vulkan's list), and, where Vulkan's name of it is
/// known, for vkd3d-proton's and DXVK's own filters (a part of the name).
pub fn card_env(c: &Card) -> Vec<(String, String)> {
    let mut v = Vec::new();
    if !c.vendor.is_empty() && !c.device.is_empty() {
        v.push(("MESA_VK_DEVICE_SELECT".to_string(), format!("{}:{}!", c.vendor, c.device)));
    }
    if !c.vk_name.is_empty() {
        v.push(("VKD3D_FILTER_DEVICE_NAME".to_string(), c.vk_name.clone()));
        v.push(("DXVK_FILTER_DEVICE_NAME".to_string(), c.vk_name.clone()));
    }
    v
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn vulkaninfo_of_two_cards() {
        let t = "GPU0:\n\tdeviceName = Example Arc B000 Graphics\n\tdeviceType = PHYSICAL_DEVICE_TYPE_DISCRETE_GPU\n\tvendorID = 0x8086\n\tdeviceID = 0xe20b\n\tdriverInfo = Mesa 26.3.1\nVkPhysicalDeviceMemoryProperties:\n\tmemoryHeaps: count = 2\n\t\tmemoryHeaps[0]:\n\t\t\tsize   = 12465471488 (0x2e7000000) (11.61 GiB)\n\t\t\tflags: count = 1\n\t\t\t\tMEMORY_HEAP_DEVICE_LOCAL_BIT\n\t\tmemoryHeaps[1]:\n\t\t\tsize   = 33554432000\n\t\t\tflags:\n\t\t\t\tNone\nGPU1:\n\tdeviceName = Example Radeon Graphics\n\tdeviceType = PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU\n\tvendorID = 0x1002\n\tdeviceID = 0x164e\n";
        let d = parse_vulkaninfo(t);
        assert_eq!(d.len(), 2);
        assert_eq!((d[0].vendor.as_str(), d[0].device.as_str(), d[0].kind.as_str(), d[0].local_mb), ("8086", "e20b", "discrete_gpu", 11888));
        assert_eq!(d[1].kind, "integrated_gpu");
        let f = Facts {
            cards: vec![
                Card { slot: "0000:0e:00.0".into(), vendor: "1002".into(), integrated: true, vram_mb: 512, ..Default::default() },
                Card { slot: "0000:03:00.0".into(), vendor: "8086".into(), device: "e20b".into(), vram_mb: 11888, vk_name: "Example Arc B000 Graphics".into(), ..Default::default() },
            ],
            ..Default::default()
        };
        assert_eq!(f.card_for("").unwrap().slot, "0000:03:00.0");
        assert_eq!(f.card_for("0000:0e:00.0").unwrap().kind(), "amd");
        let env = card_env(f.card_for("").unwrap());
        assert_eq!(env[0], ("MESA_VK_DEVICE_SELECT".into(), "8086:e20b!".into()));
        assert_eq!(env[1].1, "Example Arc B000 Graphics");
    }
}
