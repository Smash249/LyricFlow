import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
guard let logo = NSImage(contentsOfFile: CommandLine.arguments[2]) else {
    fatalError("Cannot load LyricFlow logo")
}
let version = CommandLine.arguments[3]
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

// Leave the system step list above the badge and the navigation buttons below it.
func sidebar(_ filename: String, color: NSColor) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 160, pixelsHigh: 142,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current?.imageInterpolation = .high
    logo.draw(in: NSRect(x: 48, y: 75, width: 64, height: 64))
    let name = NSAttributedString(string: "LyricFlow", attributes: [
        .font: NSFont.systemFont(ofSize: 16, weight: .bold), .foregroundColor: color
    ])
    name.draw(at: NSPoint(x: (160 - name.size().width) / 2, y: 50))
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(filename))
}

try sidebar("Sidebar.png", color: NSColor(calibratedRed: 0.10, green: 0.16, blue: 0.23, alpha: 1))
try sidebar("SidebarDark.png", color: .white)

let pages: [String: (welcome: String, conclusion: String)] = [
    "en": ("Desktop lyrics and live audio visualization.\n\nQuit LyricFlow before continuing. The installer will place the app in /Applications.",
           "Open LyricFlow from Applications.\n\nClick the LyricFlow icon in the menu bar to customize lyrics and the visualizer."),
    "zh-Hans": ("桌面歌词与实时频谱\n\n如果 LyricFlow 正在运行，请先退出。安装器会将应用放入「应用程序」文件夹。",
                "从「应用程序」打开 LyricFlow。\n\n点击菜单栏中的 LyricFlow 图标，即可调整歌词样式与频谱效果。"),
    "zh-Hant": ("桌面歌詞與即時頻譜\n\n若 LyricFlow 正在執行，請先結束。安裝程式會將 App 放入「應用程式」資料夾。",
                "從「應用程式」開啟 LyricFlow。\n\n按一下選單列中的 LyricFlow 圖示，即可調整歌詞樣式與頻譜效果。"),
    "ja": ("デスクトップ歌詞とリアルタイムスペクトラム\n\nLyricFlow を終了してください。「アプリケーション」にインストールされます。",
           "「アプリケーション」から LyricFlow を開きます。\n\nメニューバーのアイコンをクリックすると、歌詞とスペクトラムの設定を変更できます。"),
    "ko": ("데스크톱 가사와 실시간 스펙트럼\n\n실행 중인 LyricFlow를 종료하세요. 앱은 응용 프로그램 폴더에 설치됩니다.",
           "응용 프로그램 폴더에서 LyricFlow를 여세요.\n\n메뉴 막대의 아이콘을 클릭하여 가사와 스펙트럼을 설정하세요."),
    "fr": ("Paroles sur le bureau et spectre audio en temps réel.\n\nQuittez LyricFlow avant de continuer. L’application sera installée dans Applications.",
           "Ouvrez LyricFlow depuis Applications.\n\nCliquez sur son icône dans la barre des menus pour personnaliser les paroles et le spectre audio."),
    "de": ("Songtexte auf dem Desktop und Echtzeit-Spektrum.\n\nBeende LyricFlow vor der Installation. Die App wird im Ordner „Programme“ installiert.",
           "Öffne LyricFlow über „Programme“.\n\nKlicke auf das Symbol in der Menüleiste, um Songtexte und Spektrum anzupassen."),
    "es": ("Letras en el escritorio y espectro de audio en tiempo real.\n\nCierra LyricFlow antes de continuar. Se instalará en Aplicaciones.",
           "Abre LyricFlow desde Aplicaciones.\n\nHaz clic en su icono en la barra de menús para personalizar las letras y el espectro."),
    "it": ("Testi sul desktop e spettro audio in tempo reale.\n\nChiudi LyricFlow prima di continuare. L’app verrà installata in Applicazioni.",
           "Apri LyricFlow da Applicazioni.\n\nFai clic sulla sua icona nella barra dei menu per personalizzare i testi e lo spettro."),
    "pt-BR": ("Letras na mesa e espectro de áudio em tempo real.\n\nEncerre o LyricFlow antes de continuar. Ele será instalado em Aplicativos.",
              "Abra o LyricFlow em Aplicativos.\n\nClique no ícone na barra de menus para personalizar as letras e o espectro."),
    "ru": ("Тексты песен на рабочем столе и спектр звука в реальном времени.\n\nЗакройте LyricFlow перед установкой. Приложение будет установлено в папку «Программы».",
           "Откройте LyricFlow из папки «Программы».\n\nНажмите значок в строке меню, чтобы настроить отображение текста и спектра.")
]

for (language, page) in pages {
    let folder = output.appendingPathComponent(language + ".lproj")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (file, body) in [("Welcome.rtf", page.welcome), ("Conclusion.rtf", page.conclusion)] {
        let text = NSMutableAttributedString(string: "LyricFlow  \(version)\n\n",
            attributes: [.font: NSFont.boldSystemFont(ofSize: 20)])
        text.append(NSAttributedString(string: body, attributes: [.font: NSFont.systemFont(ofSize: 14)]))
        let data = try text.data(from: NSRange(location: 0, length: text.length),
                                 documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        try data.write(to: folder.appendingPathComponent(file))
    }
}
