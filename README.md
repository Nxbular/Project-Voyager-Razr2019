# 🚀 Open-Source LineageOS Custom ROM for Motorola Razr (2019/2020)

Welcome to the open-source custom ROM repository for the **Motorola Razr (2019/2020)** (Codename: `voyager`). This project provides a clean, highly optimized deployment framework built entirely on open-source contributions and is directly **based on MisterZtr's** LineageOS source trees and configurations.

This guide walks you through compiling the custom ROM from this repository and freshly installing the resulting system image while overcoming dynamic partition constraints, bypassing bootloader security loops, and preserving cellular connectivity.

⚠️ CRITICAL DISCLAIMER: PROCEED AT YOUR OWN RISK
Modifying your phone's operating system firmware, unlocking the bootloader, and flashing custom images carries a non-zero risk of permanently bricking your device. By using this repository or following this guide, you acknowledge that you are solely responsible for any damage, data loss, or hardware failure that may occur. Neither the developers nor the contributors can be held liable for dead hardware.
---

## ⚠️ Critical Prerequisites & Rules

* **The eSIM Profile Restriction:** The Motorola Razr (2019/2020) handles cellular connectivity purely via eSIM. This custom ROM cannot independently download or provision new carrier eSIM profiles. You **MUST** fully activate your cellular plan on the original factory Motorola stock firmware before proceeding. The custom ROM seamlessly reads active profiles already physically burned onto the chip, but it cannot program a new one.
* **Data Wipe Warning:** Unlocking your bootloader and executing a partition format will permanently erase all local hardware storage. Ensure your critical data is securely backed up before executing terminal commands.

---

## 🏗️ How to Build & Compile Yourself

This project includes an automated build script to simplify the compilation of the LineageOS 23.2 GSI.

### Prerequisites
Before running the build script, ensure your environment meets the following requirements:
* **Java 17:** Required for the Android build system.
* **Repo Tool:** The Android `repo` tool must be installed and available in your PATH.
* **Disk Space:** A significant amount of free space (100GB+) is recommended for source syncing and compilation.

### Running the Build Script
The `install.sh` script automates the entire process: syncing source, applying patches, and building the image.

```bash
chmod +x install.sh
./install.sh
```

During the execution, you will be prompted to choose:
1. **Build Variant:** Vanilla (No Google Apps) or GAPPS (With Google Apps).
2. **File System:** EXT4 (Recommended for Razr, Read-Write) or EROFS (Read-Only).
3. **Action:** Full installation/sync or Resume/Recover.

### Build Output
Once the process completes successfully, the resulting system image will be located at:
`images/LineageOS-23.2-Voyager-system.img`

This image is what you will use in **Step 4** of the Installation Manual.

## 📲 Step-by-Step Installation Manual

### Step 1: Unlock the Bootloader

1. In your working stock firmware, navigate to **Settings** > **About Phone**, and tap **Build Number** 7 times to enable Developer Options.
2. Go to **Settings** > **System** > **Developer Options** and toggle both **USB Debugging** and **OEM Unlocking** to ON.
3. Power off the device, then hold **Power + Volume Down** to enter fastboot mode.
4. Request your unique unlock key from Motorola's official website and execute:

```bash
fastboot oem unlock YOUR_UNIQUE_KEY

```

*Note: This step automatically triggers a hardware safety wipe.*

### Step 2: Boot into Fastbootd Mode

Modern Motorola devices handle the custom operating system structure inside a logical "super" block partition. To write files to dynamic blocks, you must shift your hardware interface into the userspace fastboot sub-layer:

```bash
fastboot reboot fastboot

```

🛑 **Important:** Look closely at your folding screen panel. The interface configuration must explicitly display **FASTBOOTD** in large lettering across the top before continuing. Do not skip this step, or flash sequences will fail.

### Step 3: Disable Android Verified Boot (AVB)

To permanently silence the integrity verification loops that cause unofficial firmware selections to be rejected by the bootloader, flash your stock `vbmeta.img` with verification flags disabled:

```bash
fastboot --disable-verity --disable-verification flash vbmeta vbmeta.img

```

### Step 4: Flash the Custom ROM System Image

Take the raw `system.img` file (either generated from your custom compilation step or extracted from our release builds) and flash it directly onto the active dynamic partition layout:

```bash
fastboot flash system system.img

```

*Allow the terminal configuration to finish sending and writing all individual sparse chunks sequentially until it returns a final confirmation message.*

### Step 5: Format Local Storage & Wipe Cache

Eliminate old factory Motorola encryption keys, credential states, and conflicting file system indexes to prevent an instantaneous loop on the startup animation:

```bash
fastboot -w

```

### Step 6: Boot the Custom ROM Firmware

Command the hardware layout to boot into your newly configured LineageOS environment:

```bash
fastboot reboot

```

*Please give the device roughly **1 to 5 minutes** on the initial startup animation. The internal layer requires processing time to unpack software variables, initialize hardware bindings, and scale the interface components to cleanly match the folding matrix.*

---

## 🛠️ Quick Troubleshooting Matrix

| Symptoms | Identified Problem Source | Practical Correction Method |
| --- | --- | --- |
| **Stuck on Moto Logo** | Disabling parameters skipped during the VBMeta verification bypass. | Re-enter fastbootd mode and flash your `vbmeta.img` file with the `--disable-verity` and `--disable-verification` flags. |
| **No Network Connection** | Custom ROM setup attempted over an unprovisioned or empty eSIM chip. | Use the Motorola Rescue and Smart Assistant (RSA) tool to revert to stock firmware, activate your carrier cellular profile first, and restart the guide. |
| **Partition Write Error** | Flash script executed inside the basic bootloader layer. | Move into the userspace fastboot environment by executing the command `fastboot reboot fastboot`. |

---

## 🤝 Open Source Credits & Acknowledgments

* **MisterZtr** — For engineering the highly optimized open-source LineageOS custom ROM base layout utilized here.
* **Andy Yan** — For maintaining vital source infrastructure mappings supporting independent custom development projects.
