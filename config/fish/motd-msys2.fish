# $KYAULabs: motd.fish,v 1.5.2 2026/07/08 kyau Exp $
# Windows 11 / MSYS2 support added. IMPORTANT: native Windows console exes
# (cmd.exe, powershell.exe, tasklist, wmic) can hang indefinitely when
# spawned from inside mintty/MSYS2 without a real console attached - this
# bit us in testing. So this file avoids them wherever an MSYS2-native
# alternative exists (/proc, hostname -I, ps -W, nproc) and wraps any
# unavoidable native-exe fallback in `timeout` so it can never freeze the
# shell again.
#
# Requirements for full functionality on MSYS2:
#   pacman -S openssl coreutils procps-ng
#   powershell.exe only used as a last-resort fallback, always timeout-boxed

# Platform detection {{{
# _motd_is_windows is the single source of truth for "are we on MSYS2".
# It does NOT rely on FISH_PLATFORM (which may already be set by a global
# config.fish to something that doesn't literally equal "Windows") or on
# `uname -s` glob matching alone (which can vary across MSYS2 environments
# - MSYS, MINGW64, UCRT64, CLANG64, ...). $MSYSTEM is exported by every
# MSYS2 shell environment and is the most reliable signal.
function _motd_is_windows
        if set -q MSYSTEM
                return 0
        end
        switch (uname -s)
                case 'MINGW*' 'MSYS*' 'CYGWIN*'
                        return 0
        end
        return 1
end

# Run a native Windows console command with a hard timeout so a
# mintty/ConPTY hang can never freeze the whole shell again. Prints
# nothing (empty string) if `timeout` isn't available or the command
# doesn't finish in time - callers already treat empty output as "unknown".
function _motd_safe_run
        if not type -q timeout
                return 1
        end
        timeout 3 $argv
end

# FISH_PLATFORM is still used for the Linux vs BSD-ish branches below, so
# set it sanely, but Windows checks throughout this file call
# _motd_is_windows directly rather than comparing FISH_PLATFORM strings.
if _motd_is_windows
        set -g FISH_PLATFORM "Windows"
        # Stop MSYS from rewriting single-slash args (/c, /FI, ...) into paths
        set -gx MSYS2_ARG_CONV_EXCL "*"
else if test (uname -s) = "Linux"
        set -g FISH_PLATFORM "Linux"
else if not set -q FISH_PLATFORM
        set -g FISH_PLATFORM (uname -s)
end

function _motd_hostname
        string lower (test -r /proc/sys/kernel/hostname; and cat /proc/sys/kernel/hostname; or hostname)
end
# }}}

# ANSI
set -l _fish_hostname (_motd_hostname | cut -d '.' -f 1)
set -g ANSI $HOME/dot/ansi/$_fish_hostname.ans
set -g _SSL_DOMAINS "hexforged.com" "kyau.net" "kyau.org" "kyaulabs.com" "voidbbs.com"
set -g _SERVICES "docker" "libvirtd" "mariadb" "nginx" "nftables" "php-fpm" "sshd" "unbound" "unrealircd"

# Padding/Remove Color {{{
function get_padding
        set -l space ""
        for i in (seq 1 $argv[1])
                set space " "$space
        end
        printf $space
end
function remove_color
        printf $argv | perl -pe 's/\x1b.*?[mGKH]//g'
end
# }}}
# Windows service helper {{{
# Best-effort mapping of the Linux service names in $_SERVICES to the
# Windows process image that provides the equivalent role. Anything with
# no sane Windows equivalent (libvirtd, nftables) is treated as inactive.
# Uses `ps -W` (MSYS2's own process lister, exposes Windows processes too)
# instead of tasklist.exe - no native console exe is spawned, so this can't
# hang like tasklist/cmd/powershell can under mintty.
function _motd_win_service_active
        set -l svc $argv[1]
        set -l proc "none"
        switch $svc
                case docker
                        set proc "dockerd.exe"
                case mariadb
                        set proc "mysqld.exe"
                case nginx
                        set proc "nginx.exe"
                case php-fpm
                        set proc "php-cgi.exe"
                case sshd
                        set proc "sshd.exe"
                case unbound
                        set proc "unbound.exe"
                case unrealircd
                        set proc "unrealircd.exe"
                case '*'
                        set proc "none"
        end
        if test "$proc" = "none"
                return 1
        end
        if not type -q ps
                return 1
        end
        ps -W 2>/dev/null | grep -qi -- "$proc"
end
# }}}
# Warning {{{
function _motd_warning
        set -l cols (tput cols 2>/dev/null; or echo 80)
        set -l left "  . here be dragons"
        set -l _user (set -q USER; and echo $USER; or echo $USERNAME)
        set -l lastlogin "n/a"
        if type -q last
                if test "$FISH_PLATFORM" = "Linux"
                        set lastlogin (last -2 -R $_user | head -2 | cut -c 20- | sed -n 2p | sed -r 's/(.*) -.*/\1/')
                else if test "$FISH_PLATFORM" != "Windows"
                        set lastlogin (last -2 kyau | head -2 | cut -c 45- | sed -n 2p | sed -r "s/(.*) -.*/\1/")
                end
        end
        set -l tty (tty 2>/dev/null | sed -r 's/\/dev\/(.*)/\1/' | sed -r 's/\///')
        test -z "$tty"; and set tty "?"
        set -l right ".tty/$tty"
        set -l padding (get_padding (math $cols - (echo "$left$right" | string length)))
        printf " \x1b[38;5;124m \u2026 here be dragons\x1b[0m$padding\x1b[38;5;242m\$tty\x1b[0m\x1b[38;5;240m/$tty\n"
end
# }}}
# Distribution & Kernel Version {{{
function _motd_getdistro
        # No native Windows exe here at all: MSYS2 ships a working
        # /etc/os-release (PRETTY_NAME="MSYS2"), so this reuses the exact
        # same grep-based path as every other OS, just with its own case.
        set -l text (grep "PRETTY_NAME" /etc/*release 2>/dev/null | sed -r 's/.*PRETTY_NAME="(.*)"$/\1/' | head -1)
        set -l ver (uname -r | sed -r 's/(.*)-(.*)-.*/\1-\2/')
        set -l kernel "$ver"
        switch $text
                case 'Arch*'
                        printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;32m ▲ \\x1b[38;5;252march\\x1b[38;5;32mlinux\\x1b[0m %-40s \\x1b[38;5;237m░░░·\\x1b[0m\\n" "$kernel"

                case 'CentOS*'
                        printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;199m ☼ \\x1b[38;5;226mcentos\\x1b[0m \\x1b[38;5;252m%-43s\\x1b[0m \\x1b[38;5;237m░░░·\\x1b[0m\\n" "$kernel"
                case 'Debian*'
                        printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;199m ₪ \\x1b[38;5;5mdebian\\x1b[0m $kernel                                     \\x1b[38;5;237m░░░·\\x1b[0m\\n"
                case 'OpenBSD*'
                        printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;199m ≈ \\x1b[38;5;226mopenbsd\\x1b[0m $kernel                                        \\x1b[38;5;237m░░░·\\x1b[0m\\n"
                case 'MSYS2*'
                        printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;27m ⊞ \\x1b[38;5;252mmsys2\\x1b[0m %-42s \\x1b[38;5;237m░░░·\\x1b[0m\\n" "$kernel"
                case '*'
                        if _motd_is_windows
                                printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m\\x1b[38;5;27m ⊞ \\x1b[38;5;252mwindows\\x1b[0m %-40s \\x1b[38;5;237m░░░·\\x1b[0m\\n" "$kernel"
                        else
                                printf "$text $kernel"
                        end
        end
end
# }}}
# Hostname & IPs {{{
function _motd_network
        set -l fullhost (_motd_hostname)
        if _motd_is_windows
                # hostname -I is MSYS2-native (no subprocess to a Windows
                # console exe); only fall back to ipconfig, timeout-boxed,
                # if that comes up empty.
                set -l iplist ""
                if type -q hostname
                        set iplist (string trim (hostname -I 2>/dev/null))
                end
                if test -z "$iplist"
                        set iplist (string trim (_motd_safe_run ipconfig 2>/dev/null | grep -i "IPv4 Address" | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | tr '\r\n' ' '))
                end
                printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m   \\x1b[38;5;242m%-24s\\x1b[0m \\x1b[38;5;240m%-27s \\x1b[38;5;237m░\\x1b[38;5;242m:\\x1b[0m\\n" "$fullhost" "($iplist)"
        else if test $FISH_PLATFORM = "Linux"
                set -l iplist (string trim (ip -4 -o addr show scope global | awk '{gsub(/\/.*/,"",$4); print $4}' | tr '\r\n' ' '))
                printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m   \\x1b[38;5;242m%-24s\\x1b[0m \\x1b[38;5;240m%-27s \\x1b[38;5;237m░\\x1b[38;5;242m:\\x1b[0m\\n" "$fullhost" "($iplist)"
        else
                set -l iplist (cat /etc/systemip)
                printf " \\x1b[38;5;242m│\\x1b[38;5;237m░\\x1b[0m   \\x1b[38;5;242m$fullhost\\x1b[0m \\x1b[38;5;240m%-33s \\x1b[38;5;237m░\\x1b[38;5;242m:\\x1b[0m\\n" "($iplist)"
        end
end
# }}}
# Sysinfo {{{
set -g _sysinfo_count
function _motd_sysinfo
        set -l _sysinfo_cpus
        set -l _sysinfo_vcpu
        set -l _sysinfo_ram
        set -l _sysinfo_cpu_cache
        set -l _sysinfo_cpu_speed

        if _motd_is_windows
                # MSYS2 emulates /proc/cpuinfo and /proc/meminfo with real
                # data, so prefer those (fast, no subprocess) over spawning
                # PowerShell. PowerShell is only ever used as a last resort
                # and is always timeout-boxed via _motd_safe_run.
                set -l _sysinfo_cpu ""
                if test -r /proc/cpuinfo
                        set _sysinfo_cpu (cat /proc/cpuinfo | grep 'model name' | head -1 | cut -f3- -d ' ' | tr -s ' ' | sed -e 's/(R)//g' -e 's/(TM)//g' -e 's/ CPU / /g' -e 's/Intel/Intel®/g' -e 's/AMD/AMD®/g')
                end
                if test -z "$_sysinfo_cpu"
                        set _sysinfo_cpu (_motd_safe_run powershell.exe -NoProfile -Command "(Get-CimInstance Win32_Processor).Name" 2>/dev/null | string trim | head -1)
                end
                test -z "$_sysinfo_cpu"; and set _sysinfo_cpu "unknown CPU"

                if type -q nproc
                        set _sysinfo_vcpu (nproc)
                else if test -r /proc/cpuinfo
                        set _sysinfo_vcpu (grep -ioP 'processor\t:' /proc/cpuinfo | wc -l)
                else
                        set _sysinfo_vcpu "?"
                end

                set -l _sysinfo_ram 0
                if test -r /proc/meminfo
                        set -l _memkb (awk '/MemTotal/ {print $2}' /proc/meminfo)
                        if test -n "$_memkb"
                                set _sysinfo_ram (math -s0 "$_memkb / 1024")
                        end
                end
                if test "$_sysinfo_ram" -eq 0
                        set -l _sysinfo_ram_bytes (_motd_safe_run powershell.exe -NoProfile -Command "(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory" 2>/dev/null | string trim)
                        if test -n "$_sysinfo_ram_bytes"
                                set _sysinfo_ram (math -s0 "$_sysinfo_ram_bytes / 1024 / 1024")
                        end
                end

                printf "      \\x1b[38;5;244mcpu\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n" "$_sysinfo_cpu"
                printf "      \\x1b[38;5;244mvcpu\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n" "$_sysinfo_vcpu"
                printf "      \\x1b[38;5;244mram\\x1b[0m\\x1b[38;5;240m/%dMB\\x1b[0m\\n" "$_sysinfo_ram"

                # No /proc equivalent for physical disks on MSYS2. Both wmic
                # and powershell are native console exes, so both go
                # through _motd_safe_run; if neither returns in time this
                # just silently shows no disk lines instead of hanging.
                # Matches the Linux branch below: SIZE, not model/caption
                # (long model strings were overlapping the services panel).
                set -l _sysinfo_hdd_bytes
                if type -q wmic
                        set _sysinfo_hdd_bytes (_motd_safe_run wmic diskdrive get size 2>/dev/null | string trim | string match -rv '^$' | string match -rv '^Size$')
                end
                if test (count $_sysinfo_hdd_bytes) -eq 0
                        set _sysinfo_hdd_bytes (_motd_safe_run powershell.exe -NoProfile -Command "(Get-CimInstance Win32_DiskDrive).Size" 2>/dev/null | string trim)
                end
                set -l _sysinfo_hdd
                for b in $_sysinfo_hdd_bytes
                        set -l b (string trim $b)
                        test -z "$b"; and continue
                        set -a _sysinfo_hdd (math -s0 "$b / 1024 / 1024 / 1024")"G"
                end
                set -l i 1
                for disk in $_sysinfo_hdd
                        printf "      \\x1b[38;5;244mdisk%d\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n" $i "$disk"
                        set i (math $i + 1)
                end
                set _sysinfo_count (math (count $_sysinfo_hdd) + 2)
                return
        end

        switch (uname -m)
                case x86_64 x86
                        set _sysinfo_cpu_sockets (lscpu | awk '/Socket\(s\)/ {print $2}')
                        set -l _sysinfo_cpu (cat /proc/cpuinfo | grep 'model name' | head -1 | cut -f3- -d ' ' |  tr -s ' ' | sed -e 's/(R)//g' -e 's/(TM)//g' -e 's/ CPU / /g' -e 's/Intel/Intel®/g' -e 's/AMD/AMD®/g')
                        set _sysinfo_cpus (string split " @ " $_sysinfo_cpu)
                        set _sysinfo_cpu_cache (math (awk '/cache size/ {print $4}' /proc/cpuinfo | head -n 1) / 1024)
                        set _sysinfo_cpu_speed (math -s2 (awk '/cpu MHz/ {print $4}' /proc/cpuinfo | head -n 1) / 1000)
                        set _sysinfo_vcpu (grep -ioP 'processor\t:' /proc/cpuinfo | wc -l)
                        set _sysinfo_ram (math (awk '/DirectMap4k/ {print $2}' /proc/meminfo) + (awk '/DirectMap2M/ {print $2}' /proc/meminfo))
                        set -l _sysinfo_ram2 (awk '/DirectMap1G/ {print $2}' /proc/meminfo)
                        if test -n "$_sysinfo_ram2"
                                set _sysinfo_ram (math $_sysinfo_ram + $_sysinfo_ram2)
                        end
                        set _sysinfo_ram (math -s0 $_sysinfo_ram / 1024 + 1)
                        set _sysinfo_ram (math "round($_sysinfo_ram / 8) * 8")
                        for i in (seq 1 $_sysinfo_cpu_sockets)
                                printf "      \\x1b[38;5;244mcpu\\x1b[0m\\x1b[38;5;240m/%s (%sM Cache, %sGHz)\\x1b[0m\\n" $_sysinfo_cpus[1] "$_sysinfo_cpu_cache" "$_sysinfo_cpu_speed"
                        end
                case armv6l armv7l
                        switch (cat /proc/cpuinfo | awk '/^Hardware/{print $3}')
                                case ODROID-XU4
                                        printf "      \\x1b[38;5;244mcpu0\\x1b[0m\\x1b[38;5;240m/ARM® Cortex-A15 (32K Cache, 2.0GHz)\\x1b[0m\\n"
                                        printf "      \\x1b[38;5;244mcpu1\\x1b[0m\\x1b[38;5;240m/ARM® Cortex-A7 (32K Cache, 1.4GHz)\\x1b[0m\\n"
                                case BCM2835
                                        set -l _sysinfo_cpu (lscpu | awk '/^Model name/{print $3}')
                                        set _sysinfo_cpu_speed (math -s2 (lscpu | awk '/CPU max MHz/ {print $4}') / 1000)
                                        printf "      \\x1b[38;5;244mcpu1\\x1b[0m\\x1b[38;5;240m/ARM® %s (32K Cache, %sGHz)\\x1b[0m\\n" "$_sysinfo_cpu" "$_sysinfo_cpu_speed"
                                case '*'
                                        printf "      \\x1b[38;5;244mcpu\\x1b[0m\\x1b[38;5;240m/unknown\\x1b[0m\\n"
                        end
                        set _sysinfo_vcpu (grep -ioP 'processor\t:' /proc/cpuinfo | wc -l)
                        set _sysinfo_ram (math -s0 (awk '/MemTotal/ {print $2}' /proc/meminfo) / 1024)
        end
        set -l _sysinfo_hdd (lsblk -nd | grep -v " rom " | awk '{print $4}')
        #printf "      \\x1b[38;5;244mcpu\\x1b[0m\\x1b[38;5;240m/%s (%s Cache, %s)\\x1b[0m\\n" "$_sysinfo_cpus" "$_sysinfo_cpu_cache" "$_sysinfo_cpu_speed"
        printf "      \\x1b[38;5;244mvcpu\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n" "$_sysinfo_vcpu"
        printf "      \\x1b[38;5;244mram\\x1b[0m\\x1b[38;5;240m/%dMB\\x1b[0m\\n" "$_sysinfo_ram"
        for i in (seq (count $_sysinfo_hdd))
                printf "      \\x1b[38;5;244mdisk%d\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n" $i $_sysinfo_hdd[$i]
        end
        set _sysinfo_count (math (count $_sysinfo_hdd) + 2)
end
# }}}
# Services {{{
function _motd_services
        set -l firstRun true
        set -l _services_all
        for index in (seq (count $_SERVICES))
                set -l service $_SERVICES[$index]
                if _motd_is_windows
                        if _motd_win_service_active $service
                                set -a _services_all $service
                        end
                else
                        set -l serviceStatus (systemctl show -p ActiveState $service.service | sed 's/ActiveState=//g')
                        if test $serviceStatus = "active"
                                set -a _services_all $service
                        end
                end
                #set -l serviceStatus (systemctl show -p ActiveState $service.socket | sed 's/ActiveState=//g')
                #if test $serviceStatus = "active"
                #       set -a _services_all $service
                #end
        end
        set _sysinfo_count_end 0
        if test $_sysinfo_count -gt (math (count $_services_count) + 2)
                set -l _tmp_val (math $_sysinfo_count - (math (count $_services_count) + 4))
                if test $_tmp_val -lt 0
                        set _tmp_val 0
                end
                set _sysinfo_count_end (string join "" "\\x1b[" "$_tmp_val" "B")
        end
        set -l _motd_padding (string join "" "\\x1b[" "$_sysinfo_count" "A")
        printf "$_motd_padding\\x1b[25C\\x1b[38;5;238m─│────\\x1b[38;5;235m─\\x1b[38;5;238m─\\x1b[38;5;235m─────────────────\\x1b[38;5;172mservices\\x1b[38;5;235m─┐\\x1b[0m\n"
        for index in (seq (count $_services_all))
                set -l service $_services_all[$index]
                set -l serviceStatus
                if _motd_is_windows
                        if _motd_win_service_active $service
                                set serviceStatus "active"
                        else
                                set serviceStatus "inactive"
                        end
                else
                        if test (systemctl show -p ActiveState $service | sed 's/ActiveState=//g') = "inactive"
                                set serviceStatus (systemctl show -p SubState $service.socket | sed 's/SubState=//g')
                        else
                                set serviceStatus (systemctl show -p SubState $service | sed 's/SubState=//g')
                        end
                        switch $serviceStatus
                                case running exited listening
                                        set serviceStatus "active"
                                case '*'
                                        set serviceStatus "inactive"
                        end
                end
                set -l _service_length (math (string length $service) + (string length $serviceStatus) + 3)
                set -l _service_width (math 30 - $_service_length)
                set -l _service_space " "
                for i in (seq $_service_width)
                        set _service_space "$_service_space "
                end
                if test $firstRun = true
                        printf "\\x1b[26C\\x1b[38;5;238m│\\x1b[0m " ""
                else
                        printf "\\x1b[26C\\x1b[38;5;235m│\\x1b[0m " ""
                end
                if test $serviceStatus = "active"
                        printf "\\x1b[38;5;34m▪ \\x1b[38;5;244m$service$_service_space\\x1b[38;5;34m$serviceStatus\\x1b[0m"
                else
                        printf "\\x1b[38;5;124m▫ \\x1b[38;5;244m$service$_service_space\\x1b[38;5;124m$serviceStatus\\x1b[0m"
                end
                if test $firstRun = true
                        printf " \\x1b[38;5;235m·\\x1b[0m\n"
                        set firstRun false
                else
                        printf " \\x1b[38;5;238m│\\x1b[0m\n"
                end
        end
        printf "\\x1b[26C\\x1b[38;5;235m└──────────────────────·─\\x1b[38;5;242m──\\x1b[38;5;247m·─\\x1b[38;5;242m────\\x1b[38;5;247m┘\\x1b[0m\\n$_sysinfo_count_end" ""
end
# }}}
# SSL {{{
function _motd_ssl
        if not type -q openssl
                return
        end
        printf "\n\\x1b[25C\\x1b[38;5;238m─│───────────────────\\x1b[38;5;172mcertificates\\x1b[38;5;238m─┐\\x1b[0m\n" ""
        set -l _certificate_now (date +"%Y-%m-%d %H:%M:%S")
        set -l _certificate_now_timestamp (date -d "$_certificate_now" +%s)
        for index in (seq (count $_SSL_DOMAINS))
                set -l domain $_SSL_DOMAINS[$index]
                set -l certTime (openssl s_client -connect $domain:443 < /dev/null 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
                set -l _certificate_time (date -d "$certTime" +"%Y-%m-%d %H:%M:%S")
                set -l _certificate_timestamp (date -d "$certTime" +%s)
                set -l sign ""
                set -l ending ""
                if test $_certificate_timestamp -gt $_certificate_now_timestamp
                        set sign "\\x1b[38;5;34m▪\\x1b[0m"
                        if type -q datediff
                                set _certificate_time (datediff -f "%dd %Hh" -i "%Y-%m-%d %H:%M:%S" -i "%Y-%m-%d %H:%M:%S" "$_certificate_now" "$_certificate_time")
                        else
                                set -l diffsec (math $_certificate_timestamp - $_certificate_now_timestamp)
                                set -l days (math -s0 "$diffsec / 86400")
                                set -l hours (math -s0 "($diffsec % 86400) / 3600")
                                set _certificate_time (string join "" "$days" "d " "$hours" "h")
                        end
                        set ending "\\x1b[38;5;34m$_certificate_time\\x1b[0m"
                else
                        set sign "\\x1b[38;5;124m‼\\x1b[0m"
                end
                set -l _certificate_length (math (string length $domain) + (string length $_certificate_time) + 3)
                set -l _certificate_width (math 30 - $_certificate_length)
                set -l _certificate_space " "
                for i in (seq $_certificate_width)
                        set _certificate_space "$_certificate_space "
                end

                printf "\\x1b[26C\\x1b[38;5;238m│\\x1b[0m " ""
                printf "$sign \\x1b[38;5;248m$domain$_certificate_space$ending"
                printf " \\x1b[38;5;238m│\\x1b[0m\n"
        end
        printf "\\x1b[26C\\x1b[38;5;235m└───────────────────·─\\x1b[38;5;242m─\\x1b[1;39m·─\\x1b[38;5;242m─\\x1b[1;39m─\\x1b[38;5;242m──────\\x1b[38;5;255m┘\\x1b[0m\\n" ""
end
# }}}
# Uptime {{{
function _motd_get_uptime
        if type -q uptime
                set -l p (uptime -p 2>/dev/null)
                if test -n "$p"
                        echo $p | cut -d ' ' -f2-
                        return
                end
                set -l raw (uptime 2>/dev/null | string trim)
                if test -n "$raw"
                        echo $raw
                        return
                end
        end
        if _motd_is_windows
                set -l uptime_sec (_motd_safe_run powershell.exe -NoProfile -Command "[int]((Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).TotalSeconds" 2>/dev/null | string trim)
                if test -n "$uptime_sec"
                        set -l days (math -s0 "$uptime_sec / 86400")
                        set -l hours (math -s0 "($uptime_sec % 86400) / 3600")
                        set -l mins (math -s0 "($uptime_sec % 3600) / 60")
                        printf "%sd %sh %sm" $days $hours $mins
                        return
                end
        end
        printf "unknown"
end
# }}}

_motd_warning
if test -r "$ANSI"
        cat $ANSI | sed -e 's/^/ /g'
end
printf " \\x1b[38;5;255m┌\\x1b[38;5;242m────\\x1b[38;5;235m─·\\x1b[38;5;242m─\x1b[38;5;235m─·─────────────────────────────────────────────────┐\\n"
_motd_getdistro
_motd_network
printf " \\x1b[38;5;235m·\\x1b[38;5;237m░\\x1b[38;5;233m── \\x1b[38;5;235m· \\x1b[38;5;242m· \\x1b[1;37m· \\x1b[38;5;242m· \\x1b[38;5;235m·\\x1b[0m \\x1b[38;5;233m───────────────────────────────────────────\\x1b[38;5;237m░\\x1b[38;5;242m│\\x1b[0m\\n"
set -l _motd_uptime (_motd_get_uptime)
printf " \\x1b[38;5;235m│\\x1b[38;5;237m░░░ \\x1b[38;5;242muptime\\x1b[38;5;240m: %-45s\\x1b[38;5;237m░\\x1b[38;5;242m│\\x1b[0m\\n" "$_motd_uptime"
printf " \\x1b[38;5;235m└─────────────────────────────────────────────·─\\x1b[38;5;242m─\\x1b[1;39m·─\\x1b[38;5;242m─\\x1b[1;39m─\\x1b[38;5;242m──────\\x1b[38;5;255m┘\\x1b[0m\\n"
_motd_sysinfo
set -l _lastlog_ip "n/a"
if type -q last
        set -l _lastlog (string split " " (last -1 -w | sed -n 's/  */ /gp' | sed -n 1p))
        if test (count $_lastlog) -ge 3
                set _lastlog_ip $_lastlog[3]
        end
end
printf "      \\x1b[38;5;244mlast\\x1b[0m\\x1b[38;5;240m/%s\\x1b[0m\\n\\n" "$_lastlog_ip"
_motd_services
set -q HOSTNAME; or set -gx HOSTNAME (_motd_hostname)
if test "$HOSTNAME" = "orbit.kyaulabs"
        or test "$HOSTNAME" = "baal.kyaulabs"
        _motd_ssl
end

# vim: ts=2 sw=2 noet :
