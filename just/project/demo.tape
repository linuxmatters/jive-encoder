# Terminal demo for Jive Encoder (recorded with ntrecord)
Output /tmp/jive-encoder-demo.mp4

Require ./jive-encoder

Set Shell /bin/sh
Set FontFamily "Fira Code"
Set FontSize 16
Set Columns 84
Set Rows 24
Set Padding 14
Set Framerate 16
Set TypingSpeed 27ms
Set Theme "Catppuccin Mocha"

Sleep 400ms
Type "./jive-encoder testdata/LMP67.flac testdata/67.md"
Sleep 300ms
Enter

Wait+Screen@30s /Update frontmatter with new values/
Sleep 600ms
Type "n"
Enter

Wait+Screen@10s /Frontmatter not updated/
Sleep 400ms
Screenshot pages/demo-still.png
Sleep 2s
