# Bluetooth

## Recover a soft-blocked adapter

BlueZ can detect `hci0` while the adapter is powered off.
In this state, `bluetoothctl connect` can report `br-connection-adapter-not-powered`,
and `scan on` can fail with `org.bluez.Error.NotReady`.
An adapter can show `Pairable: yes` while powered off.

If `bluetoothctl power on` fails with `org.bluez.Error.Failed`, check the Bluetooth radio blocks:

```sh
sudo rfkill list bluetooth
```

On the IdeaPad, `ideapad_bluetooth` showed no blocks,
while `hci0` showed `Soft blocked: yes` and `Hard blocked: no`.
Check the `hci0` entry when both entries appear.

Clear the software block, verify that `hci0` shows `Soft blocked: no`, then power on the adapter:

```sh
sudo rfkill unblock bluetooth
sudo rfkill list bluetooth
bluetoothctl power on
bluetoothctl show
```

Once `bluetoothctl show` reports `Powered: yes`, retry the connection using the device's Bluetooth address:

```sh
bluetoothctl connect 8C:A3:EC:14:AF:E9
```
