# Christ Watches

<img src="mosaic.jpg" width="220" alt="Byzantine mosaic of Christ">

This is a Mac menu bar app that keeps you accountable for how you talk to people. You give it a list of words. When you type one, or yell in all caps, it rings a church bell, takes a screenshot, and tells you to pray a Jesus Prayer.

> Lord Jesus Christ, Son of God, have mercy on me, a sinner.

## Install

You need:

- A Mac with Apple silicon, on macOS 15 or later
- Xcode's command line tools (`xcode-select --install`)

Then run:

```bash
git clone https://github.com/JohnVonDrashek/christ-watches.git
cd christ-watches
./build.sh
```

This puts the app in your Applications folder and opens it. macOS will ask you to allow three things:

- **Input Monitoring**, so it can see what you type
- **Screen Recording**, so it can take the screenshot
- **Notifications**, so it can tell you

If you see a triangle in the menu bar instead of Christ, one of those is still off. Click it to see which one.

If you use Do Not Disturb, add Christ Watches to its allowed apps or you won't see the notifications.

## Pick your words

Click Christ in the menu bar, then **Edit Word List**. It comes with some common swears and insults to start you off.

```
# One word or phrase per line
shut up
idiot*
```

The `*` catches any ending, so `idiot*` also catches "idiots" and "idiotic".

## Yelling

It also catches 20 characters in a row in capitals, with Caps Lock or Shift. With Shift, it takes at least 9 different letters, so holding it to run in a game doesn't count as yelling. Spaces and punctuation count toward the 20 and numbers don't. A lowercase letter starts the count over, and so does pressing Return or clicking.

## What it keeps

- Screenshots of your whole screen, which could have other people's messages in them. They stay until you delete them.
- The last few words you typed, in memory only. They never get saved.

Nothing leaves your Mac.

## What it misses

- Anything you paste or dictate
- Password fields, which macOS hides from it

## Good to know

- It opens when you log in. You can turn that off in its menu.
- The bell rings even in Do Not Disturb.

## Credits

The mosaic is from the 12th century and is in Monreale Cathedral in Sicily. The photo is from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Cathedral_(Monreale)_-_Chapel_of_S._Paul_ceiling_medallion_Pantocrator.jpg).

## License

[MIT](LICENSE)
