#!/usr/bin/env bash

set -Eeuo pipefail

shutdown_after=false

show_help() {
    cat <<'EOF'
Käyttö:

  ./ubuntu-update.sh
      Päivittää järjestelmän.

  ./ubuntu-update.sh --shutdown
      Päivittää järjestelmän ja sammuttaa tietokoneen onnistuneen
      päivityksen jälkeen.

  ./ubuntu-update.sh --help
      Näyttää tämän ohjeen.
EOF
}

# Käsitellään komentorivivalinnat.
while (($# > 0)); do
    case "$1" in
        --shutdown)
            shutdown_after=true
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            printf 'Tuntematon valinta: %s\n\n' "$1" >&2
            show_help >&2
            exit 2
            ;;
    esac

    shift
done

# Skripti pitää ajaa tavallisena käyttäjänä.
# Vain tarvittavat komennot suoritetaan sudolla.
if ((EUID == 0)); then
    echo "Aja skripti tavallisena käyttäjänä, älä sudo-komennolla." >&2
    exit 1
fi

echo "Tarkistetaan sudo-oikeudet..."
sudo -v

# Pidetään sudo-istunto voimassa pitkän päivityksen ajan.
# Näin automaattinen sammutus ei jää odottamaan salasanaa.
(
    while true; do
        sudo -n -v || exit
        sleep 60
    done
) &

sudo_keepalive_pid=$!

cleanup() {
    kill "$sudo_keepalive_pid" 2>/dev/null || true
    wait "$sudo_keepalive_pid" 2>/dev/null || true
}

trap cleanup EXIT

update_command=(
    bash -c '
        set -Eeuo pipefail

        printf "\nPäivitetään pakettiluettelo...\n"
        sudo apt-get update

        printf "\nAsennetaan saatavilla olevat päivitykset...\n"
        sudo apt-get upgrade
    '
)

echo
echo "Estetään lukitus, valmiustila ja sammutus päivityksen ajaksi."

# GNOME-esto estää erityisesti työpöydän idle-tilan ja lukituksen.
# systemd-esto estää järjestelmätason suspendin, horrostilan ja sammutuksen.
if command -v gnome-session-inhibit >/dev/null 2>&1 &&
   [[ -n "${XDG_CURRENT_DESKTOP:-}" ]]; then

    if ! gnome-session-inhibit \
        --app-id "ubuntu-update-script" \
        --reason "Järjestelmäpäivitys on käynnissä" \
        --inhibit "idle:suspend" \
        systemd-inhibit \
            --what="sleep:idle:shutdown" \
            --who="ubuntu-update-script" \
            --why="Järjestelmäpäivitys on käynnissä" \
            --mode="block" \
            "${update_command[@]}"; then

        echo
        echo "Päivitys epäonnistui tai keskeytettiin." >&2
        echo "Tietokonetta ei sammuteta." >&2
        exit 1
    fi

else
    echo "GNOME-istuntoa ei löytynyt."
    echo "Käytetään pelkkää systemd-valmiustilan estoa."

    if ! systemd-inhibit \
        --what="sleep:idle:shutdown" \
        --who="ubuntu-update-script" \
        --why="Järjestelmäpäivitys on käynnissä" \
        --mode="block" \
        "${update_command[@]}"; then

        echo
        echo "Päivitys epäonnistui tai keskeytettiin." >&2
        echo "Tietokonetta ei sammuteta." >&2
        exit 1
    fi
fi
echo
echo "Päivitys valmistui onnistuneesti."
echo "Valmiustilan ja lukituksen estot on poistettu."

if [[ "$shutdown_after" == true ]]; then
    echo "Tietokone sammutetaan."

    # Lopetetaan sudon ylläpitoprosessi ennen sammutusta.
    cleanup
    trap - EXIT

    sudo systemctl poweroff
fi
