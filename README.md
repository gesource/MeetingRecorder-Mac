# MeetingRecorder

macOS向けのミーティング録音・録画アプリケーション。Zoom、Teams、Google Meetなどのオンラインミーティングで、マイク入力とシステムオーディオを同時にキャプチャし、1つのファイルとして保存します。

## 主な機能

- **音声録音** — マイク入力とシステムオーディオをリアルタイムにミキシングしてWAVファイルに保存（48kHz / ステレオ / 16bit or 24bit）
- **画面録画** — 画面をMP4（H.264映像 + AAC音声）で同時録画。解像度・FPS・ビットレートを設定可能
- **録音制御** — カウントダウン開始、一時停止/再開、録音時間上限による自動停止
- **音量調整** — マイク・システムオーディオそれぞれの音量スライダーとミュートボタン
- **レベルメーター** — リアルタイムの音声レベル表示
- **グローバルホットキー** — デフォルト ⌘⇧R で録音の開始/停止
- **メニューバー** — 録音状態を示すメニューバーアイコン
- **常に手前に表示** — ミーティング中でもウィンドウを常に前面に配置

## 動作環境

- **macOS 15.0 (Sequoia) 以降**
- **Apple Silicon (M1/M2/M3/M4)**

## 必要な権限

アプリの初回起動時に以下の権限が求められます。

| 権限 | 用途 |
|------|------|
| マイク | ミーティング中の自分の音声を録音 |
| 画面収録 | システムオーディオ（相手の音声）と画面のキャプチャ |

**システム設定 → プライバシーとセキュリティ** からそれぞれ許可してください。

## ビルド

```bash
xcodebuild build -scheme MeetingRecorder -destination 'platform=macOS'
```

外部依存パッケージはありません。Apple標準フレームワークのみ使用しています。

## テスト

```bash
# 全テスト
xcodebuild test -scheme MeetingRecorder -destination 'platform=macOS' -only-testing:MeetingRecorderTests

# テストスイート指定
xcodebuild test -scheme MeetingRecorder -destination 'platform=macOS' -only-testing:MeetingRecorderTests/WAVHeaderTests

# テストメソッド指定
xcodebuild test -scheme MeetingRecorder -destination 'platform=macOS' -only-testing:MeetingRecorderTests/WAVHeaderTests/headerSize
```

## 使い方

1. アプリを起動し、権限を許可する
2. 保存先フォルダを選択する
3. マイクデバイスを選択する（マイク録音を有効にする場合）
4. 赤い録音ボタンを押して録音を開始する
5. 停止ボタンを押すと、保存先に `recording_YYYYMMDD_HHMMSS.wav`（画面録画ON時は `.mp4` も同時出力）が保存される

詳しい操作方法は [使い方マニュアル](docs/manual.md) を参照してください。

## 出力ファイル

| 形式 | 仕様 | 生成条件 |
|------|------|----------|
| WAV | 48kHz / ステレオ / PCM / 16bit or 24bit | 常に生成 |
| MP4 | H.264映像 + AAC 128kbps音声 | 画面録画ON時 |

## 技術スタック

- **Swift / SwiftUI** — UI
- **ScreenCaptureKit** — マイク・システムオーディオ・画面のキャプチャ（macOS 15+ `captureMicrophone`）
- **AVFoundation** — MP4ファイル書き込み（AVAssetWriter）
- **Accelerate (vDSP)** — 音声処理・ミキシング
- **Swift Concurrency** — actor ベースのスレッドセーフな音声パイプライン

## ライセンス

個人使用専用。
