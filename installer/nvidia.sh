# Sort an NVIDIA GPU (from lspci text) into a driver group.
# open    = Turing and newer: nvidia-open (official repos)
# legacy  = Maxwell, Pascal, Volta: nvidia-580xx (AUR)
# nouveau = older or unrecognised: mesa only
nvidia_class() {
    local line
    line=$(grep -i nvidia <<< "$1" || true)
    if grep -qE '\b(TU|GA|AD|GB)[0-9]{3}' <<< "$line"; then
        echo open
    elif grep -qE '\b(GM|GP|GV)[0-9]{3}' <<< "$line"; then
        echo legacy
    else
        echo nouveau
    fi
}
