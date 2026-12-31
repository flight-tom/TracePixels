# 影片素材

[TracePixels](https://github.com/flight-tom/TracePixels) 的宣傳短片與教學影片原檔。這些檔案不會進入 App，建置也用不到。

| 檔案 | 內容 |
|---|---|
| `promo/tracepixels-promo.mp4` | [宣傳短片](https://youtu.be/WK_tK6d9vMQ)的原檔，29.5 秒，1920×1080、60 fps，英文旁白與字幕 |
| `promo/tracepixels-promo.en.srt` | 宣傳短片的英文字幕（畫面上已經有字幕，這份給 YouTube 上傳用） |
| `promo/tracepixels-promo-thumbnail.png` | 宣傳短片縮圖，1280×720 |
| `promo/tracepixels-promo-poster.png` | README 用的縮圖，在上面那張加了播放鈕（GitHub 不能內嵌 YouTube 播放器，所以用圖片連過去） |
| `promo/source/` | 宣傳短片的製作程式與旁白 |
| `tutorial/tracepixels-tutorial-master.mp4` | [教學影片](https://youtu.be/gh-9ra7YQvY)的高畫質原檔；README 內嵌的是壓縮到 10 MB 以下的版本 |
| `tutorial/tracepixels-tutorial-poster.png` | README 用的教學影片縮圖，加了播放鈕 |
| `tutorial/tracepixels-tutorial.en.srt`、`tutorial/tracepixels-tutorial-thumbnail.jpg`、`tutorial/narration.py` | 教學影片的英文字幕、縮圖與旁白稿 |

## 素材來源與授權

- **旁白**：[Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) 語音模型（Apache-2.0）的 `af_heart` 聲音，是 AI 合成語音，不是真人。
- **配樂與音效**：宣傳短片的音樂與音效全部由 `promo/source/audio.py` 以數學運算合成，是原創曲，沒有使用取樣、素材庫或 AI 音樂模型。
- **字型**：Archivo 與 Inter，SIL Open Font License 1.1，授權全文在 `promo/source/fonts/`。
- **畫面**：編輯器畫面與匯出的圖片由真正的 App 輸出；桌面、選取框與聊天視窗是示意動畫。訂單、姓名、電子郵件與電話都是虛構的（`example.com` 與 `555-01xx` 是保留給範例使用的）。

## 重新製作宣傳短片

需要 Node.js、ffmpeg、Google Chrome，以及裝有 `kokoro-onnx`、`faster-whisper`、`numpy`、`soundfile` 的 Python。以下在 `materials/promo/source/` 執行；Chrome 不在 `/Applications` 時用 `CHROME` 環境變數指定。

```bash
npm install && mkdir -p img frames build
cp ../../../TracePixels/Resources/Assets.xcassets/AppIcon.appiconset/icon_1024.png img/icon.png

# 1. 示範頁面，再用真正的編輯器輸出每一步的畫面（PROMO_DIR 要放在內建磁碟，否則 macOS 會停下來詢問權限）
mkdir -p /tmp/promo-frames && node shot.mjs mock.html 1000 600 2 /tmp/promo-frames/mock.png
cp PromoFrames.swift ../../../TracePixelsTests/                     # 跑完一定要刪掉，它不是測試
(cd ../../.. && TEST_RUNNER_PROMO_DIR=/tmp/promo-frames xcodebuild -project TracePixels.xcodeproj -scheme TracePixels \
  -testLanguage en -destination 'platform=macOS' -derivedDataPath build/DerivedData \
  -only-testing:TracePixelsTests/PromoFrames test)
rm ../../../TracePixelsTests/PromoFrames.swift; cp /tmp/promo-frames/* frames/

# 2. 旁白、時間軸與字幕、配樂（旁白沒改就略過 tts.py，直接用 voice/ 裡的檔案）
python tts.py <kokoro-v1.0.onnx> <voices-v1.0.bin> 1.1
python timing.py && python audio.py

# 3. 預覽、算圖、編碼
node render.mjs --at 2.6,12.4,28 build
node render.mjs build/video.mkv 2 && ./encode.sh build/video.mkv ../tracepixels-promo.mp4
node shot.mjs thumb.html 1280 720 1 ../tracepixels-promo-thumbnail.png
node shot.mjs poster.html 1280 720 1 ../tracepixels-promo-poster.png   # 要在上一行之後
node shot.mjs 'poster.html#tutorial' 1280 720 1 ../../tutorial/tracepixels-tutorial-poster.png
```

改旁白文字時改 `lines.json`；`timing.py` 會依每個字的時間重排畫面，但總長要維持在 30 秒以內。
