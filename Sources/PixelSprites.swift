import AppKit
import Foundation

/// 三个智能体的高辨识度 14x14 品牌像素小人与多帧动画渲染器：
/// 1. Claude: 1:1 复刻官方 Clawd（暖赤陶橘 #D97757 + 方头横臂 + 标志性四条小短腿）
/// 2. Antigravity: Google 四色光点（蓝/红/黄/绿）+ Gemini 四芒星(✦)反重力悬浮小精灵
/// 3. Codex: OpenAI 翡翠绿 (#10A37F) + 终端提示符 `>_` 像素代码小人
enum PixelSprites {
    private static let palette: [Character: NSColor] = [
        // Claude — 官方 Clawd 暖赤陶橘
        "O": NSColor(calibratedRed: 0.85, green: 0.47, blue: 0.34, alpha: 1.0), // #D97757 主色
        "L": NSColor(calibratedRed: 0.96, green: 0.66, blue: 0.50, alpha: 1.0), // 顶部高光
        "D": NSColor(calibratedRed: 0.62, green: 0.28, blue: 0.16, alpha: 1.0), // 底部阴影
        // Antigravity — 蓝紫太空小猫 + 反重力荧光青
        "b": NSColor(calibratedRed: 0.26, green: 0.52, blue: 0.96, alpha: 1.0), // 太空蓝 #4285F4
        "P": NSColor(calibratedRed: 0.49, green: 0.36, blue: 1.00, alpha: 1.0), // 梦幻紫 #7C5CFF
        "V": NSColor(calibratedRed: 0.67, green: 0.58, blue: 1.00, alpha: 1.0), // 浅紫耳廓高光
        "C": NSColor(calibratedRed: 0.22, green: 0.83, blue: 1.00, alpha: 1.0), // 荧光青护目镜/推进焰
        "A": NSColor(calibratedRed: 0.66, green: 0.93, blue: 1.00, alpha: 1.0), // 冰白反光高光
        "p": NSColor(calibratedRed: 1.00, green: 0.59, blue: 0.73, alpha: 1.0), // 可爱粉腮红
        "N": NSColor(calibratedRed: 0.10, green: 0.13, blue: 0.30, alpha: 1.0), // 深空底色
        // Codex — OpenAI 翡翠绿 + 极简终端白黑
        "T": NSColor(calibratedRed: 0.06, green: 0.64, blue: 0.50, alpha: 1.0), // OpenAI 绿 #10A37F
        "M": NSColor(calibratedRed: 0.24, green: 0.94, blue: 0.68, alpha: 1.0), // 终端亮绿光标
        "H": NSColor(calibratedRed: 0.91, green: 0.93, blue: 0.96, alpha: 1.0), // 银白机身
        "B": NSColor(calibratedRed: 0.52, green: 0.59, blue: 0.68, alpha: 1.0), // 机身阴影
        "K": NSColor(calibratedRed: 0.04, green: 0.12, blue: 0.10, alpha: 1.0), // 终端黑绿屏
        // 通用点缀
        "E": NSColor(calibratedRed: 0.06, green: 0.06, blue: 0.08, alpha: 1.0), // 眼睛黑
        "W": NSColor(calibratedRed: 1.00, green: 1.00, blue: 1.00, alpha: 1.0), // 纯白星光 / z 气泡
        "Y": NSColor(calibratedRed: 0.99, green: 0.77, blue: 0.16, alpha: 1.0), // 告警黄
    ]

    // MARK: - 1. Claude (立体暖橘 Clawd 小蟹 · 带高光阴影质感 + 克制迈步)

    private static let claudeWorking: [[String]] = [
        [
            "..............",
            "......Y.......",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            ".OOOOOOOOOOOO.",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O.....O.....",
            "..............",
            "..............",
            "..............",
        ],
        [
            "..............",
            "..............",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            ".OOOOOOOOOOOO.",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            ".....O.....O..",
            "..............",
            "..............",
            "..............",
        ],
        [
            "..............",
            ".....Y........",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOOEOOOEOO..",
            ".OOOOOOOOOOOO.",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O.....O.....",
            "..............",
            "..............",
            "..............",
        ],
        [
            "..............",
            "..............",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            ".OOOOOOOOOOOO.",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            ".....O.....O..",
            "..............",
            "..............",
            "..............",
        ],
    ]

    private static let claudeWaiting: [[String]] = [
        [
            "......YY......",
            "......YY......",
            "......YY......",
            ".O..........O.",
            ".O.LLLLLLLL.O.",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O..O..O..O..",
            "..............",
            "..............",
            "..............",
        ],
        [
            "......WW......",
            "......YY......",
            ".O....YY....O.",
            ".O.LLLLLLLL.O.",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..............",
            "..............",
            "..............",
            "..............",
            "..............",
        ],
    ]

    private static let claudeIdle: [[String]] = [
        [
            "..........WW..",
            "...........W..",
            "..........WW..",
            "..............",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEEOOEEOO..",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O..O..O..O..",
            "..............",
            "..............",
        ],
        [
            "...........WW.",
            "............W.",
            "...........WW.",
            "..............",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEEOOEEOO..",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O..O..O..O..",
            "..............",
            "..............",
        ],
        [
            "..............",
            ".........WW...",
            "..........W...",
            ".........WW...",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEOOOEOOO..",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O..O..O..O..",
            "..............",
            "..............",
        ],
        [
            "..............",
            "..........WW..",
            "...........W..",
            "..........WW..",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OOEEOOEEOO..",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..O..O..O..O..",
            "..O..O..O..O..",
            "..............",
            "..............",
        ],
    ]

    private static let claudeOffline: [[String]] = [
        [
            "..............",
            "..............",
            "..............",
            "..............",
            "...LLLLLLLL...",
            "..OOOOOOOOOO..",
            "..OODDOODDOO..",
            ".OOOOOOOOOOOO.",
            "..OOOOOOOOOO..",
            "..DDDDDDDDDD..",
            "..D..D..D..D..",
            "..D..D..D..D..",
            "..............",
            "..............",
        ]
    ]

    // MARK: - 2. Antigravity (方案 3：蓝紫太空小猫 · 柔和微动哈基米)

    private static let agyWorking: [[String]] = [
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb..P.",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCCACCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb.P.",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCCACCCCACP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb..P.",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCCACCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
    ]

    private static let agyWaiting: [[String]] = [
        [
            "......YY......",
            "..PP..YY..PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPYYYYYYYYPP.",
            ".PPYWYYYYWYPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPYYPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "......WW......",
            "..PP..YY..PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPYYYYYYYYPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPYYPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
    ]

    private static let agyIdle: [[String]] = [
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb..P.",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCACCCCACPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
        [
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPCCCCCCCCPP.",
            ".PPCCNNNNCCPP.",
            ".PPCCCCCCCCPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "...bPPWWPPb...",
            "....bbbbbb.PP.",
            "....bbbbbb....",
            "....b....b....",
            "..............",
            "..............",
        ],
    ]

    private static let agyOffline: [[String]] = [
        [
            "..............",
            "..............",
            "..PP......PP..",
            "..PVPP..PPVP..",
            "..PPPPPPPPPP..",
            ".PPNNNNNNNNPP.",
            ".PPNCCNNCCNPP.",
            ".PPNNNNNNNNPP.",
            "..PPpWWWWpPP..",
            "...PPPPPPPP...",
            "....bbbbbb.P..",
            "....bbbbbb.PP.",
            "....b....b....",
            "..............",
        ]
    ]

    // MARK: - 3. Codex (OpenAI 翡翠绿 + 标志性 `>_` 终端代码小人 · 克制迈步版)

    private static let codexWorking: [[String]] = [
        [
            ".....TTTT.....",
            "......TT......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKMKKKKKKKH.",
            ".HKMKKKMMMKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B.........",
            "..............",
        ],
        [
            ".....TMMT.....",
            "......TT......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKMKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTMMTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            ".........B....",
            "..............",
        ],
        [
            ".....TTTT.....",
            "......MM......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKMKKKKKKKH.",
            ".HKMKKKMMMKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B.........",
            "..............",
        ],
        [
            ".....TMMT.....",
            "......TT......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKMKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            ".........B....",
            "..............",
        ],
    ]

    private static let codexWaiting: [[String]] = [
        [
            "......YY......",
            "......YY......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKKKKYYKKKKH.",
            ".HKKKKYYKKKKH.",
            ".HKKKKYYKKKKH.",
            ".HKKKKKKKKKKH.",
            ".HBBBBBBBBBBH.",
            ".H.HHYYYYHH.H.",
            "...BBBBBBBB...",
            "....B....B....",
            "..............",
            "..............",
        ],
        [
            "......WW......",
            "......YY......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKKYKKKKYKKH.",
            ".HKKKKYYKKKKH.",
            ".HKKKKKKKKKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHYYYYHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "..............",
            "..............",
        ],
    ]

    private static let codexIdle: [[String]] = [
        [
            ".....TTTT.....",
            "......TT......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKTKKKKKKKH.",
            ".HKTKKKTTTKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B....B....",
            "..............",
        ],
        [
            "..............",
            ".....TTTT.....",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKTKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B....B....",
            "..............",
        ],
        [
            ".....TMMT.....",
            "......TT......",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKMKKKKKKKKH.",
            ".HKKMKKKKKKKH.",
            ".HKMKKKMMMKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B....B....",
            "..............",
        ],
        [
            "..............",
            ".....TTTT.....",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKTKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "....B....B....",
            "..............",
        ],
    ]

    private static let codexOffline: [[String]] = [
        [
            "..............",
            ".....TTTT.....",
            "..HHHHHHHHHH..",
            ".HKKKKKKKKKKH.",
            ".HKTKKKKKKKKH.",
            ".HKKTKKKKKKKH.",
            ".HKTKKKTTTKKH.",
            ".HKKKKKKKKKKH.",
            "..BBBBBBBBBB..",
            "...HHTTTTHH...",
            "...BBBBBBBB...",
            "....B....B....",
            "..............",
            "..............",
        ]
    ]

    static func frames(for kind: AgentKind, state: AgentActivityState) -> [[String]] {
        switch (kind, state) {
        case (.claude, .working): return claudeWorking
        case (.claude, .waiting): return claudeWaiting
        case (.claude, .idle): return claudeIdle
        case (.claude, .offline): return claudeOffline
        case (.agy, .working): return agyWorking
        case (.agy, .waiting): return agyWaiting
        case (.agy, .idle): return agyIdle
        case (.agy, .offline): return agyOffline
        case (.codex, .working): return codexWorking
        case (.codex, .waiting): return codexWaiting
        case (.codex, .idle): return codexIdle
        case (.codex, .offline): return codexOffline
        }
    }

    private static var cgImageCache: [String: CGImage] = [:]

    private static func cachedCGImage(
        kind: AgentKind,
        state: AgentActivityState,
        frameIndex: Int,
        flippedHorizontally: Bool
    ) -> CGImage? {
        let spriteFrames = frames(for: kind, state: state)
        guard !spriteFrames.isEmpty else { return nil }
        let idx = frameIndex % spriteFrames.count
        let cacheKey = "\(kind.rawValue)-\(state.rawValue)-\(idx)-\(flippedHorizontally ? 1 : 0)"
        if let cached = cgImageCache[cacheKey] {
            return cached
        }

        let grid = spriteFrames[idx]
        let rows = grid.count
        guard rows > 0 else { return nil }
        let cols = grid[0].count
        guard cols > 0 else { return nil }

        var pixels = [UInt8](repeating: 0, count: rows * cols * 4)
        for (r, rowStr) in grid.enumerated() {
            var c = 0
            for ch in rowStr {
                if ch != ".", let color = palette[ch], let rgb = color.usingColorSpace(.sRGB) {
                    let drawCol = flippedHorizontally ? (cols - 1 - c) : c
                    let offset = (r * cols + drawCol) * 4
                    pixels[offset + 0] = UInt8(max(0, min(255, Int(rgb.redComponent * 255))))
                    pixels[offset + 1] = UInt8(max(0, min(255, Int(rgb.greenComponent * 255))))
                    pixels[offset + 2] = UInt8(max(0, min(255, Int(rgb.blueComponent * 255))))
                    pixels[offset + 3] = UInt8(max(0, min(255, Int(rgb.alphaComponent * 255))))
                }
                c += 1
            }
        }

        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        let image = CGImage(
            width: cols,
            height: rows,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: cols * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
        if let image {
            cgImageCache[cacheKey] = image
        }
        return image
    }

    /// 将当前帧的像素精灵以预缓存 CGImage 一次性锐利贴图（极低 CPU）
    static func draw(
        kind: AgentKind,
        state: AgentActivityState,
        frameIndex: Int,
        in rect: NSRect,
        bounceOffsetY: CGFloat = 0,
        flippedHorizontally: Bool = false
    ) {
        guard let ctx = NSGraphicsContext.current?.cgContext,
              let cgImage = cachedCGImage(
                kind: kind,
                state: state,
                frameIndex: frameIndex,
                flippedHorizontally: flippedHorizontally
              ) else { return }

        let targetRect = NSRect(
            x: rect.origin.x,
            y: rect.origin.y + bounceOffsetY,
            width: rect.width,
            height: rect.height
        )
        ctx.interpolationQuality = .none
        ctx.draw(cgImage, in: targetRect)
    }

    /// 生成 Control Strip / 菜单栏用的三色微缩像素小人徽标图（暖橘 + 谷歌蓝 + 翡翠绿）
    static func makeTrayIcon(size: NSSize = NSSize(width: 22, height: 18)) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        defer { image.unlockFocus() }

        let grid: [String] = [
            "..............",
            "..OO..P.P.TT..",
            ".OEOO.PCP.TMT.",
            "..OO..PPP.TT..",
            "..OO..bbb.TT..",
            ".O..O.b.b.T.T.",
            "..............",
        ]
        let rows = grid.count
        let cols = grid[0].count
        let cell = min(size.width / CGFloat(cols), size.height / CGFloat(rows))
        let ox = (size.width - cell * CGFloat(cols)) / 2
        let oy = (size.height - cell * CGFloat(rows)) / 2

        for (r, rowStr) in grid.enumerated() {
            let fr = rows - 1 - r
            var c = 0
            for ch in rowStr {
                if ch != ".", let color = palette[ch] {
                    color.setFill()
                    NSRect(x: ox + CGFloat(c) * cell, y: oy + CGFloat(fr) * cell, width: cell, height: cell).fill()
                }
                c += 1
            }
        }
        image.isTemplate = false
        return image
    }
}
