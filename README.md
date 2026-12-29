# ROS 1 Messages

Ten message packages for ROS Melodic and Noetic cover camera timing, state
traces, hover thrust, rigid state, multirotor and ground trajectories, PX4
control diagnostics, Scout, scene geometry and ground vehicle reset.

Install individual packages or the aggregate for your distribution.

```sh
sudo apt install "ros-${ROS_DISTRO}-xgc-ros-msgs"
rosmsg show scout_msgs/ScoutStatus
```

See [NOTICE](NOTICE) for licensing by component.

## Encoded camera contract

`FrameTiming` accompanies every encoded frame. Its source timestamp and frame
ID exactly match the associated `foxglove_msgs/CompressedVideo` fields or
`sensor_msgs/CompressedImage` header. The `(stream_id, epoch, frame_sequence)`
tuple identifies the published frame. `source_sequence` independently preserves
the device or simulator sequence.

The native source time, its clock-to-ROS offset and uncertainty, dequeue time,
and host publication time are separate fields. A driver with no defensible
clock mapping must set `source_time_valid=false`. It must not substitute
arrival or publication time as if that were capture time.

`StreamInfo` is latched and republished whenever the epoch or stream
configuration changes. It describes H264 Annex-B and MJPEG/JPEG sources, ROS
encoded transports and RTP, the source clock domain, timestamp reference,
dimensions, nominal rate, bitrate, GOP, and producer queue capacity. Epochs are
opaque non-zero tokens and change at every decoder-reference or source-time
discontinuity.

## Build

Use a catkin workspace or the container builder. The default image builds
Noetic packages. Pass the Melodic image from the CI matrix with `--image`
for Melodic packages. Each build requires an empty output directory.

```sh
.xgc2/scripts/build_debs_in_docker.sh --output-dir "$PWD/debs"
```
