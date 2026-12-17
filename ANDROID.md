# Android phone build (R-31, D-13)

Goal: put **Depths of the Hollow King** on your phone as a debug APK. It's the same game as the Linux build, with a portrait phone layout and four arrow buttons along the bottom (see 5.14 in `claude-requirements.md`).

| Command | What it does |
|---|---|
| `tools/android.sh check` | Checks Java, the Android SDK, Godot and the export templates, and tells you what's missing |
| `tools/android.sh debug` | Builds `builds/hollow-king-debug.apk`; if a phone is plugged in over USB, installs and starts it |

If Godot is a Flatpak, prefix commands with `GODOT="flatpak run org.godotengine.Godot"`.

A Google Play release (AAB, upload key, store listing) is backlog item B-14 and isn't set up yet.

---

## 1. Java

Fedora 44 ships JDK 25 (JDK 21 was removed). Godot accepts JDK 17 or newer:
```bash
sudo dnf install java-25-openjdk-devel android-tools
```
Add to `~/.bashrc`, then open a new terminal:
```bash
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk
```
If an export ever fails because of Java, use Temurin 17 instead (`sudo dnf install adoptium-temurin-java-repository`, enable it, `sudo dnf install temurin-17-jdk`, `JAVA_HOME=/usr/lib/jvm/temurin-17-jdk`).

## 2. Android SDK

If you set this up for Gone Fishing, it's already in `~/Android/Sdk`. Otherwise:
1. Download **"Command line tools only" → Linux** from https://developer.android.com/studio and unpack it:
   ```bash
   mkdir -p ~/Android/Sdk/cmdline-tools && cd ~/Android/Sdk/cmdline-tools
   unzip ~/Downloads/commandlinetools-linux_latest.zip
   mv cmdline-tools latest
   ```
2. Install the packages:
   ```bash
   ~/Android/Sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=$HOME/Android/Sdk \
     "platform-tools" "build-tools;35.0.1" "platforms;android-35"
   ```
   (Godot 4.5 uses build-tools 35.0.0; 4.7 uses 35.0.1. Installing both is harmless.)

Add to `~/.bashrc`:
```bash
export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/platform-tools
```

## 3. Godot export templates and paths

Open the project with `godot -e --path ~/git/hollow-king` and:
- **Editor → Manage Export Templates → Download and Install**. The templates must match your Godot version exactly. If the download is greyed out, get the `.tpz` for your version from https://godotengine.org/download/archive/ and use **Install from File**.
- **Editor → Editor Settings → Export → Android**: set **Java SDK Path** to your `JAVA_HOME` and **Android SDK Path** to `/home/jim/Android/Sdk`.

Close the editor. The command-line build reads these settings.

## 4. Build

```bash
cd ~/git/hollow-king
tools/android.sh check
tools/android.sh debug
```
`debug` creates a debug signing key in `~/.android/debug.keystore` the first time, then writes `builds/hollow-king-debug.apk`.

## 5. Install on the phone

**From Google Drive (no cable):**
1. Upload `builds/hollow-king-debug.apk` to drive.google.com.
2. On the phone, open it in the **Drive** app and tap **Install**.
3. The first time, Android asks to allow installs from Drive: tap **Settings → Allow from this source**, then go back.
4. If Play Protect warns about an unknown app, tap **More details → Install anyway**.

**Over USB:** turn on **Developer options → USB debugging** (tap **Settings → About phone → Build number** 7 times first), plug in, tap **Allow**, then run `tools/android.sh debug`. It installs and starts the game.

To update, build again and install the new APK over the old one. Saves are kept as long as you build on the same PC (same debug key).
