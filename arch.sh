#!/bin/sh

mnt="/data/local/tmp/chrootarch"

# Function to clean up and unmount filesystems
cleanup() {
  echo "Cleaning up and unmounting filesystems..."

  # Unmount /dev/shm if mounted
  if mountpoint -q "$mnt/dev/shm"; then
    umount "$mnt/dev/shm" || echo "Failed to unmount /dev/shm"
  fi

  # Unmount /var/cache if mounted
  if mountpoint -q "$mnt/var/cache"; then
    umount "$mnt/var/cache" || echo "Failed to unmount /var/cache"
  fi

  # Unmount /sdcard if mounted
  if mountpoint -q "$mnt/media/sdcard"; then
    umount "$mnt/media/sdcard" || echo "Failed to unmount /sdcard"
  fi

  # Unmount /dev/pts if mounted
  if mountpoint -q "$mnt/dev/pts"; then
    umount "$mnt/dev/pts" || echo "Failed to unmount /dev/pts"
  fi

  # Unmount /sys if mounted
  if mountpoint -q "$mnt/sys"; then
    umount "$mnt/sys" || echo "Failed to unmount /sys"
  fi

  # Unmount /proc if mounted
  if mountpoint -q "$mnt/proc"; then
    umount "$mnt/proc" || echo "Failed to unmount /proc"
  fi

  # Unmount /dev if mounted
  if mountpoint -q "$mnt/dev"; then
    umount "$mnt/dev" || echo "Failed to unmount /dev"
  fi

  # Remount /data without dev and suid options
  busybox mount -o remount,nodev,nosuid /data || echo "Failed to remount /data without dev,suid options"

  echo "Cleanup complete."
}

# Trap EXIT signal to ensure cleanup runs on script exit
trap cleanup EXIT

# Remount /data with dev and suid options
if ! busybox mount -o remount,dev,suid /data; then
  echo "Error: Failed to remount /data with dev,suid options."
  exit 1
fi

# Ensure the rootfs path exists
if [ ! -d "$mnt" ]; then
  echo "Error: Arch rootfs path does not exist."
  exit 1
fi

# Create necessary directories if they don't exist
[ ! -d "$mnt/dev/shm" ] && mkdir -p $mnt/dev/shm
[ ! -d "$mnt/media/sdcard" ] && mkdir -p $mnt/media/sdcard
[ ! -d "$mnt/var/cache" ] && mkdir -p $mnt/var/cache

# Mount /dev if not already mounted
if ! mountpoint -q "$mnt/dev"; then
  if ! mount -o bind /dev $mnt/dev; then
    echo "Error: Failed to bind mount /dev."
    exit 1
  fi
fi

# Mount /proc if not already mounted
if ! mountpoint -q "$mnt/proc"; then
  if ! busybox mount -t proc proc $mnt/proc; then
    echo "Error: Failed to mount /proc."
    exit 1
  fi
fi

# Mount /sys if not already mounted
if ! mountpoint -q "$mnt/sys"; then
  if ! busybox mount -t sysfs sysfs $mnt/sys; then
    echo "Error: Failed to mount /sys."
    exit 1
  fi
fi

# Mount /dev/pts if not already mounted
if ! mountpoint -q "$mnt/dev/pts"; then
  if ! busybox mount -t devpts devpts $mnt/dev/pts; then
    echo "Error: Failed to mount /dev/pts."
    exit 1
  fi
fi

# Mount /sdcard if not already mounted
if ! mountpoint -q "$mnt/media/sdcard"; then
  if ! busybox mount -o bind /sdcard $mnt/media/sdcard; then
    echo "Error: Failed to bind mount /sdcard."
    exit 1
  fi
fi

# Mount /var/cache if not already mounted
if ! mountpoint -q "$mnt/var/cache"; then
  if ! busybox mount -t tmpfs /cache $mnt/var/cache; then
    echo "Error: Failed to mount /var/cache."
    exit 1
  fi
fi

# Mount /dev/shm if not already mounted
if ! mountpoint -q "$mnt/dev/shm"; then
  if ! busybox mount -t tmpfs -o size=256M tmpfs $mnt/dev/shm; then
    echo "Error: Failed to mount /dev/shm."
    exit 1
  fi
fi

# Create a default resolv.conf if it doesn't exist
rm $mnt/etc/resolv.conf
if [ ! -f "$mnt/etc/resolv.conf" ]; then
  echo "nameserver 8.8.8.8" > "$mnt/etc/resolv.conf"
  echo "nameserver 8.8.4.4" >> "$mnt/etc/resolv.conf"
fi

# Create hosts file if it doesn't exist
rm $mnt/etc/hosts
if [ ! -f "$mnt/etc/hosts" ]; then
  echo "127.0.0.1 localhost" > "$mnt/etc/hosts"
fi

# Chroot into Arch
if ! busybox chroot $mnt /bin/su - root; then
  echo "Error: Failed to chroot into Arch."
  exit 1
fi
