# First run

## Install
1. Find your signing identity: `security find-identity -v -p codesigning`
2. Copy `Local.xcconfig.example` to `Local.xcconfig` and fill it in.
3. Run `scripts/install.sh`. The pad does nothing before step 4.
4. Click Open System Settings and turn on Trackpad under Accessibility. The window must say "The pad is ready". If it does not, quit and open the app again.

Quit the app before you ever turn its permission off. If letters act as shortcuts, press and release both Command keys.

## 1. The pointer always comes back
1. Do not hold the key. Move, click, drag, scroll. All is normal.
2. Hold left Command and move one finger. The cursor stands still. Let go of the key: the cursor moves at once. Do the same with right Command.
3. Hold the key and keep one finger still for 10 s, then move it. The cursor stays still, and the pad stays open.
4. Run `sleep 5; pkill -9 -x Trackpad`, then hold the key with one finger down. When the app ends, the cursor moves again.
5. Hold the key and scroll with two fingers. It scrolls.
6. Keep one finger on the pad with the key held, and use a mouse. The mouse moves and clicks.

## 2. The key never stays down
1. Chrome: hold the key, slide on the bottom edge (Tabs), and let go of the key during the slide. Type `a`. It must type a letter. Do this 20 times with each Command key.
2. Hold the key, tap a button, keep holding for 3 s, then press C. It copies.
3. Hold the key, press the pad on a button, type C, and let go of all. Then click and drag a window. It must not stick.
4. Click into a password field and hold the key. The pad stays closed, and typing works.
5. Hold left Command with one finger down, then press right Command too. The cursor moves again. Let go of both and type `a`. It must type a letter. Then hold right Command alone: the pad opens. Do the same with the keys swapped.

## 3. The pad
1. Chrome, middle of the pad: press on a link without moving. It opens in a new tab, as Command+click does.
2. Tap each button. It runs once, and nothing under the cursor is clicked.
3. Mute with the keyboard, then slide the volume up. The sound comes back.
4. Take a screenshot with a pad button. The indicator is not in the picture.
5. Hold the key, tap a button that opens another app, and tap again. The second tap uses the layout of the new app.
6. Make a video full screen and slide the volume. The indicator is above it.
7. Settings, Shapes: teach a shape. Click another app: the pad runs actions there again.
8. Draw a circle. The area screenshot starts.
9. Slide the volume over a white window and over a dark one. The indicator is clear glass, its text is easy to read, and nothing of it stays after the fade. Look at the whole pad too: Settings, General.

## 4. Sleep
Close the lid for a minute, wake the Mac, wait 2 s, and repeat 1.2 and 2.2.

If something fails, save the log:
`log show --last 10m --predicate 'subsystem == "dev.vladko.trackpad"' > trackpad.log`
