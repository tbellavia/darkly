#!/bin/bash

# Function to display usage
usage() {
    echo "Usage: $0 /path/to/image.iso"
    echo "  Starts a QEMU x86_64 VM with SSH port 4242 forwarded to localhost:4242"
    echo "  Example: $0 ~/Downloads/SnowCrash.iso"
    exit 1
}

# Check if ISO path was provided
if [ -z "$1" ]; then
    echo "error: No ISO path provided."
    usage
fi

# Path to the ISO
ISO_PATH="$1"

# Check if the ISO file exists
if [ ! -f "$ISO_PATH" ]; then
    echo "error: ISO file '$ISO_PATH' does not exist."
    usage
fi

# Disk image settings
DISK_IMG=disk.img
DISK_SIZE=10G
LOG_FILE=vm.log

# Create the disk image if it doesn't exist
if [ ! -f "$DISK_IMG" ]; then
    echo "[+] Creating disk image ($DISK_SIZE)..."
    qemu-img create -f qcow2 "$DISK_IMG" "$DISK_SIZE"
else
    echo "[=] Disk image already exists."
fi

# Clean up previous log
rm -f "$LOG_FILE"


case "$(uname -s)" in
  Linux*) PORT="54242" ;;
  *) PORT="4242" ;;
esac

# Launch the VM
echo "[>] Starting virtual machine with ISO: $ISO_PATH"
qemu-system-x86_64 \
    -m 2048 \
    -cdrom "$ISO_PATH" \
    -hda "$DISK_IMG" \
    -boot d \
    -netdev user,id=net0,hostfwd=tcp::${PORT}-:4242,hostfwd=tcp::80-:80 \
    -device e1000,netdev=net0 \
    -vga std \
    > "$LOG_FILE" 2>&1 &

VM_PID=$!
echo "[=] QEMU started with PID $VM_PID"
echo "[=] Logging to $LOG_FILE"

# Optional: wait until SSH is ready
echo -n "[~] Waiting for SSH on localhost:$PORT"
until nc -z localhost $PORT; do
    echo -n "."
    sleep 1
done

echo " ✅ SSH is ready!"
echo " You can now login with \`ssh level00@localhost -p $PORT\`"
