# Install Ubuntu alongside Windows and Debian Sid

This guide adds Ubuntu 26.10 Desktop as a third boot option on this UEFI machine.
The example allocates 120 GiB to Ubuntu by shrinking Debian's ext4 partition from the right.

## Confirm the disk layout

| Device in Debian | Size | Current role |
| --- | ---: | --- |
| `/dev/nvme0n1` | 931.5 GiB | Kingston SNV3S1000G |
| `/dev/nvme0n1p1` | 976 MiB | Shared EFI System Partition for Debian and Windows Boot Manager |
| `/dev/nvme0n1p2` | 898.8 GiB | Debian Sid ext4 root |
| `/dev/nvme0n1p3` | 31.7 GiB | Debian swap |
| `/dev/nvme1n1` | 465.8 GiB | Samsung SSD 970 EVO Plus with Windows and its recovery partition |

The Windows installation lives on the Samsung drive, and its active UEFI boot entry points to the Kingston EFI partition.
Disk numbering may change when booting from USB.
Match the drive model and size, then confirm each partition by size, type, and, for the shared EFI partition, PARTUUID `ab823d3a-479f-435c-94e5-19e41f3e1f3e`.

```sh
lsblk -o NAME,SIZE,MODEL,FSTYPE,PARTTYPENAME,PARTUUID,MOUNTPOINTS
```

## Prepare the installer and backups

1. Back up important files from both operating systems to external storage and verify that you can open the backups.
   Save a copy of the EFI partition's files and the output of `efibootmgr -v` with your backups.
   If Windows uses BitLocker or Device Encryption, make sure you can retrieve its recovery key from another device before changing the boot setup.
2. The ISO at `~/Downloads/ubuntu-26.10-desktop-amd64.iso` matched Canonical's published SHA-256 checksum when this guide was written.
   If you download it again, follow Canonical's signed-checksum verification steps.
   [Release checksums](https://releases.ubuntu.com/26.10/SHA256SUMS) · [Canonical's verification guide](https://ubuntu.com/tutorials/how-to-verify-ubuntu)
3. In Debian, open GNOME Disks and select a USB drive of at least 8 GB by model and capacity.
   From the drive menu, choose **Restore Disk Image**, select the ISO, and confirm the target before starting.
   This erases the USB drive.
   [Ubuntu Desktop installation guide](https://ubuntu.com/desktop/docs/en/latest/tutorial/install-ubuntu-desktop/)
4. Restart, open the firmware's one-time boot menu, and select the UEFI entry for the USB drive.
   Choose **Try Ubuntu**.
   In the live terminal, run the command below and continue when it prints `UEFI`.

   ```sh
   test -d /sys/firmware/efi && echo UEFI
   ```

## Make room on the Kingston drive

1. Open GParted in the live session.
   If it is missing, connect to the internet and install it in the live session with `sudo apt update && sudo apt install gparted`.
2. Select the Kingston drive and confirm that its large Debian ext4 partition is unmounted.
   If GParted shows it mounted, choose **Unmount** for that partition.
3. Select the Debian ext4 partition and open **Partition → Resize/Move**.
   Keep its starting position and the existing **Free space preceding** value.
   Set **Free space following** to `122880` MiB for 120 GiB.
   GParted should show the new unallocated space between Debian's root and swap partitions.
4. Review the pending operation and apply it only if it shrinks the large Kingston ext4 partition from the right.
   Leave the computer powered on until GParted finishes.
   If GParted reports an error, stop before starting the installer.
   [GParted manual](https://gparted.org/display-doc.php?name=help-manual)

## Install Ubuntu in the unallocated space

1. Launch **Install Ubuntu**, select **Interactive installation**, and choose **Manual installation** at disk setup.
2. On the Kingston drive, create one ext4 partition in the new unallocated space and assign it mount point `/`.
   This is the partition to format for Ubuntu.
3. Reuse the existing 976 MiB Kingston EFI System Partition at `/boot/efi` with formatting disabled.
   If the installer selects the EFI partition automatically, verify that it selected the existing Kingston partition and will preserve its filesystem.
4. Leave the Debian root and swap partitions and all Samsung partitions untouched.
   Review the summary and proceed only if formatting is limited to the new Ubuntu partition.
   If the installer requires formatting the shared EFI partition or proposes erasing a disk, cancel and return to manual partitioning.
   [Ubuntu Desktop installation guide](https://ubuntu.com/desktop/docs/en/latest/tutorial/install-ubuntu-desktop/)

## Verify all three systems boot

1. Restart and remove the USB when prompted.
   Use the firmware's one-time boot menu to boot `ubuntu`, `debian`, and `Windows Boot Manager` in turn.
   If it offers two Windows entries, the existing working configuration to try first is the entry pointing to the Kingston EFI partition.
   In `efibootmgr -v`, that Windows entry was `Boot0002` before installation and referenced the EFI PARTUUID above.
2. In Ubuntu, run `findmnt /` and `findmnt /boot/efi` to confirm that Ubuntu uses the new ext4 partition and the shared EFI partition.
3. If the computer starts directly into Ubuntu, use the firmware boot menu to select the other systems or set your preferred default in firmware setup.
   A missing GRUB menu entry can be bypassed with the firmware menu.
