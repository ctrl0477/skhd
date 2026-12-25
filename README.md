This is a fork of [asmvik/skhd](https://github.com/asmvik/skhd) (v0.3.9) for Apple Silicon Macs running macOS 15 or later. It adds support for the macOS 27.3 permission model; see [Permissions](#permissions).

**skhd** is a simple hotkey daemon for macOS that focuses on responsiveness and performance.
Hotkeys are defined in a text file through a simple DSL. **skhd** is able to hotload its config file, meaning that hotkeys can be edited and updated live while **skhd** is running.

**skhd** uses a pid-file to make sure that only one instance is running at any moment in time. This also allows for the ability to trigger
a manual reload of the config file by invoking `skhd --reload` at any time while an instance of **skhd** is running. The pid-file is saved
as `/tmp/skhd_$USER.pid` and so the user that is running **skhd** must have write permission to said path.
When running as a service (through launchd) log files can be found at `/tmp/skhd_$USER.out.log` and `/tmp/skhd_$USER.err.log`.

list of features

| feature                    | skhd |
|:--------------------------:|:----:|
| hotload config file        | [x]  |
| hotkey passthrough         | [x]  |
| modal hotkey-system        | [x]  |
| application specific hotkey| [x]  |
| blacklist applications     | [x]  |
| use media-keys as hotkey   | [x]  |
| synthesize a key-press     | [x]  |

### Install

*Secure Keyboard Entry* must be disabled for **skhd** to receive key-events.

**Homebrew**:

      brew install ctrl0477/tap/skhd
      skhd --start-service

**Source** (Apple Silicon, macOS 15.0 or later; building needs the macOS 27.3 SDK or later):

      git clone https://github.com/ctrl0477/skhd
      cd skhd
      make install      # release version
      make              # debug version

The binary is written to `./bin/skhd`. Copy it to a fixed location (for example `~/.local/bin/skhd`) before granting it access: macOS ties the permission to that exact file.

### Permissions

**skhd** needs permission to control other apps. Start it as a service first, so that macOS checks **skhd** itself rather than your terminal:

      skhd --start-service

**macOS 27.3 and later**

1. Print the real path of the binary. The permission is tied to this file:

       realpath "$(which skhd)"

2. Open **System Settings > Privacy & Security > System & App Protection Override**. The separate **Accessibility** list is for assistive technologies; **skhd** does not belong there.
3. macOS no longer shows a permission dialog. If **skhd** is listed under "Recently Requested", use that entry. Otherwise click **+**, press <kbd>⌘</kbd><kbd>⇧</kbd><kbd>G</kbd>, paste the path from step 1 and click **Open**.
4. Turn **skhd** on and allow it to control **all apps**, not only chosen apps.
5. **skhd** starts by itself within a few seconds. To check, run `tail /tmp/skhd_$USER.err.log`. It should end with `full access granted. restarting skhd..`.

**macOS 15.0 to 27.2**

Open **System Settings > Privacy & Security > Accessibility** and turn on **skhd** (click **+** to add it if it is not listed). **skhd** starts by itself once access is granted.

**What skhd does without access**

If access is missing, or limited to some apps, **skhd** writes which setting to change to `/tmp/skhd_$USER.err.log` and waits instead of exiting. If the event tap that receives key presses cannot be created, **skhd** logs the cause once and retries every 5 seconds.

**After rebuilding or upgrading**

The binary is ad-hoc signed, so macOS treats every new build as a new app. After replacing the binary, remove the old **skhd** entry from the permission list with **–**, add the new one as above, and run `skhd --restart-service`.

### Usage

```
--install-service: Install launchd service file into ~/Library/LaunchAgents/com.ctrl0477.skhd.plist
    skhd --install-service

--uninstall-service: Remove launchd service file ~/Library/LaunchAgents/com.ctrl0477.skhd.plist
    skhd --uninstall-service

--start-service: Run skhd as a service through launchd
    skhd --start-service

--restart-service: Restart skhd service
    skhd --restart-service

--stop-service: Stop skhd service from running
    skhd --stop-service

-V | --verbose: Output debug information
    skhd -V

-P | --profile: Output profiling information
    skhd -P

-v | --version: Print version number to stdout
    skhd -v

-c | --config: Specify location of config file
    skhd -c ~/.skhdrc

-o | --observe: Output keycode and modifiers of event. Ctrl+C to quit
    skhd -o

-r | --reload: Signal a running instance of skhd to reload its config file
    skhd -r

-h | --no-hotload: Disable system for hotloading config file
    skhd -h

-k | --key: Synthesize a keypress (same syntax as when defining a hotkey)
    skhd -k "shift + alt - 7"

-t | --text: Synthesize a line of text
    skhd -t "hello, worldシ"
```

### Configuration

The default configuration file is located at one of the following places (in order):

 - `$XDG_CONFIG_HOME/skhd/skhdrc`
 - `$HOME/.config/skhd/skhdrc`
 - `$HOME/.skhdrc`

A different location can be specified with the *--config | -c* argument.

A sample config is available [here](https://github.com/ctrl0477/skhd/blob/main/examples/skhdrc)

A list of all built-in modifier and literal keywords can be found [here](https://github.com/asmvik/skhd/issues/1)

A hotkey is written according to the following rules:
```
hotkey       = <mode> '<' <action> | <action>

mode         = 'name of mode' | <mode> ',' <mode>

action       = <keysym> '[' <proc_map_lst> ']' | <keysym> '->' '[' <proc_map_lst> ']'
               <keysym> ':' <command>          | <keysym> '->' ':' <command>
               <keysym> ';' <mode>             | <keysym> '->' ';' <mode>

keysym       = <mod> '-' <key> | <key>

mod          = 'modifier keyword' | <mod> '+' <mod>

key          = <literal> | <keycode>

literal      = 'single letter or built-in keyword'

keycode      = 'apple keyboard kVK_<Key> values (0x3C)'

proc_map_lst = * <proc_map>

proc_map     = <string> ':' <command> | <string>     '~' |
               '*'      ':' <command> | '*'          '~'

string       = '"' 'sequence of characters' '"'

command      = command is executed through '$SHELL -c' and
               follows valid shell syntax. if the $SHELL environment
               variable is not set, it will default to '/bin/bash'.
               when bash is used, the ';' delimeter can be specified
               to chain commands.

               to allow a command to extend into multiple lines,
               prepend '\' at the end of the previous line.

               an EOL character signifies the end of the bind.

->           = keypress is not consumed by skhd

*            = matches every application not specified in <proc_map_lst>

~            = application is unbound and keypress is forwarded per usual, when specified in a <proc_map>
```

A mode is declared according to the following rules:
```

mode_decl = '::' <name> '@' ':' <command> | '::' <name> ':' <command> |
            '::' <name> '@'               | '::' <name>

name      = desired name for this mode,

@         = capture keypresses regardless of being bound to an action

command  = command is executed through '$SHELL -c' and
           follows valid shell syntax. if the $SHELL environment
           variable is not set, it will default to '/bin/bash'.
           when bash is used, the ';' delimeter can be specified
           to chain commands.

           to allow a command to extend into multiple lines,
           prepend '\' at the end of the previous line.

           an EOL character signifies the end of the bind.
```

General options that configure the behaviour of **skhd**:
```
# specify a file that should be included as an additional config-file.
# treated as an absolutepath if the filename begins with '/' otherwise
# the file is relative to the path of the config-file it was loaded from.

.load "/Users/Koe/.config/partial_skhdrc"
.load "partial_skhdrc"

# prevents skhd from monitoring events for listed processes.

.blacklist [
    "terminal"
    "qutebrowser"
    "kitty"
    "google chrome"
]
```
