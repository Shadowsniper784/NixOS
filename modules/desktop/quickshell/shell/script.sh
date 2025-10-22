
path="/home/shadow/.cache/caelestia/thumbnails/$(sha1sum /home/shadow/NixOS/modules/themes/wallpapers/kurzgesagt-2.jxl | cut -d ' ' -f 1)@280x158-exact.png"

if [[ -f "$path" ]]; then
    echo "$path"
else
    echo 'start'
    # Use 'identify' to get width and height, then split into an array
    size_output=$(identify -ping -format '%w %h' /home/shadow/NixOS/modules/themes/wallpapers/kurzgesagt-2.jxl)
    # Read width and height into separate variables
    read -r width height <<< "$size_output"

    if [[ "$width" -gt 280 || "$height" -gt 158 ]]; then
        magick /home/shadow/NixOS/modules/themes/wallpapers/kurzgesagt-2.jxl -thumbnail 280x158^ -background none -gravity center -extent 280x158 -unsharp 0x.5 "$path"
    else
        cp /home/shadow/NixOS/modules/themes/wallpapers/kurzgesagt-2.jxl "$path"
    fi
    echo "$path"
fi