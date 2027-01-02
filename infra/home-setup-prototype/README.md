# PROTOTYPE: home setup test

Throwaway. Answers "Test the home setup with made-up data" (issue #20). Made-up data only.
Never commit or post `.env`, `secrets/`, addresses, emails or passwords.

## 1. Start it on the Pi

1. If SSH is off: `sudo raspi-config`, Interface Options, SSH.
2. From the laptop, at home, in `infra`: `scp -r home-setup-prototype USER@PI:finance-test`
3. On the Pi: `cd ~/finance-test && sudo ./setup.sh`. Every line should say PASS.

## 2. Open it through Tailscale

1. Turn on MagicDNS and HTTPS Certificates on the admin page's DNS tab. This publishes the Pi's machine name.
2. On the Pi: `sudo tailscale serve --bg --https=443 http://127.0.0.1:3100`, then `sudo tailscale serve status`.
3. On your phone, with Wi-Fi off and Tailscale on, open the `https://` address. It should show your own login.
4. Press the button. It should say PASS.
5. From the laptop, `curl -m 5 http://PI-HOME-ADDRESS:3100/whoami` should fail to connect.

## 3. Load the CSV from the laptop

1. Leave this running: `ssh -N -L 55432:127.0.0.1:55432 USER@PI`
2. In another window: `./load-csv-from-laptop.sh`. The password is `DB_PASSWORD` in the Pi's `.env`.

## 4. Backups

1. Copy `secrets/restic-password` into your password manager. **Without it no backup can be read.**
2. On the NAS, make a shared folder and a user that can reach only that folder. Turn on SMB 2 or newer.
   On a QNAP, also tick only Microsoft Networking under the user's application privileges.
3. In the Google Cloud console, make your own client ID, following https://rclone.org/drive/#making-your-own-client-id
   but add only the `drive.file` scope. Publish the app, or the sign-in expires after a week.
   Publishing needs a home page and privacy page under Branding. A free GitHub Pages site works.
4. On the Pi: `sudo docker compose run --rm backup rclone config`. Add two remotes:
   - `nas`: type `smb`, with the NAS address, user and password.
     At the password question choose `y`: pressing Enter leaves it blank.
   - `offsite`: type `drive`, your client ID and secret, scope `drive.file`, no browser on this machine.
     It prints a command to run on the laptop (`brew install rclone` first).
5. In `.env`, set the shared folder's name in `NAS_REPO`.
6. Create both stores:
   `sudo docker compose run --rm backup sh -c 'restic -r "$NAS_REPO" init && restic -r "$OFFSITE_REPO" init'`
7. `sudo docker compose run --rm backup`, then `sudo docker compose run --rm backup restore-check.sh`
8. `sudo systemctl enable --now finance-test-backup.timer`. Two hours later:
   `sudo journalctl -u finance-test-backup | grep -E 'PASS|FAIL'`

## 5. Power cut

1. Note the app starts from `sudo ./check.sh`. Make sure a backup has passed.
2. `sudo poweroff`, wait for the light to turn red, unplug, wait 10 seconds, plug in.
3. Touch nothing for 3 minutes. The site should open on your phone, and Home Assistant should work.
4. `sudo ./check.sh`: all PASS, and more app starts than before.

## 6. Family member

1. Save a copy of the current Tailscale policy, then merge `tailscale-policy.example.hujson` into it.
2. Check that you can still open Home Assistant and this site.
3. Invite them as a Member. They sign in on their own phone with their own login.
4. On mobile data they should see their own login, and PASS on the button.
5. `http://PI-TAILSCALE-ADDRESS:8123` should not open on their phone.
6. If they may use Home Assistant, turn on the two commented lines and move `pi:8123` to `accept`. It should now open.

## Clean up

`sudo tailscale serve --https=443 http://127.0.0.1:3100 off`, then `sudo ./remove.sh`.
