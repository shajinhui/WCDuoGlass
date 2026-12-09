import Foundation

/// 亲戚关系计算器的基础关系原子。
enum KinshipRelation: String, CaseIterable, Codable, Equatable {
    case father = "f"
    case mother = "m"
    case husband = "h"
    case wife = "w"
    case olderBrother = "ob"
    case youngerBrother = "lb"
    case olderSister = "os"
    case youngerSister = "ls"
    case son = "s"
    case daughter = "d"

    /// 按键短标题。
    var buttonTitle: String {
        switch self {
        case .father: "父"
        case .mother: "母"
        case .husband: "夫"
        case .wife: "妻"
        case .olderBrother: "兄"
        case .youngerBrother: "弟"
        case .olderSister: "姐"
        case .youngerSister: "妹"
        case .son: "子"
        case .daughter: "女"
        }
    }

    /// 在表达式中展示的口语称呼。
    var displayName: String {
        switch self {
        case .father: "爸爸"
        case .mother: "妈妈"
        case .husband: "老公"
        case .wife: "老婆"
        case .olderBrother: "哥哥"
        case .youngerBrother: "弟弟"
        case .olderSister: "姐姐"
        case .youngerSister: "妹妹"
        case .son: "儿子"
        case .daughter: "女儿"
        }
    }

    /// 该节点代表的性别（用于推导配偶关系等）。
    var isMale: Bool {
        switch self {
        case .father, .husband, .olderBrother, .youngerBrother, .son:
            true
        case .mother, .wife, .olderSister, .youngerSister, .daughter:
            false
        }
    }
}

enum UserGender: String, CaseIterable {
    case male
    case female

    var title: String {
        switch self {
        case .male: "男"
        case .female: "女"
        }
    }
}

struct KinshipResult: Equatable {
    let title: String
    let isValid: Bool
    let isUnlockMatch: Bool
}

/// 纯本地中文亲戚关系计算引擎。
enum KinshipCalculator {
    /// 密码锁目标：姥姥的弟弟（妈妈 -> 妈妈 -> 弟弟）。
    static func isUnlockChain(_ chain: [KinshipRelation]) -> Bool {
        normalize(chain) == [.mother, .mother, .youngerBrother]
    }

    /// 计算关系链的中文称呼。
    static func evaluate(chain: [KinshipRelation], userGender: UserGender) -> KinshipResult {
        if chain.isEmpty {
            return KinshipResult(title: "我", isValid: true, isUnlockMatch: false)
        }

        // 校验性别与首节点配偶冲突、以及中间节点性别冲突（如女性+妻、男性+夫）
        if let invalidMessage = validateGender(chain: chain, userGender: userGender) {
            return KinshipResult(title: invalidMessage, isValid: false, isUnlockMatch: false)
        }

        let normalized = normalize(chain)
        if normalized.isEmpty {
            return KinshipResult(title: "我", isValid: true, isUnlockMatch: false)
        }

        let unlockMatch = (normalized == [.mother, .mother, .youngerBrother])
        let key = normalized.map(\.rawValue).joined(separator: ",")

        if let direct = relationTable[key] {
            return KinshipResult(title: direct, isValid: true, isUnlockMatch: unlockMatch)
        }

        // 结合用户性别的特殊分支（例如：父母的儿子/女儿、配偶的称呼）
        if let gendered = genderedLookup(key: key, userGender: userGender) {
            return KinshipResult(title: gendered, isValid: true, isUnlockMatch: unlockMatch)
        }

        // 超长或冷门组合的兜底描述
        let fallback = fallbackTitle(for: normalized)
        return KinshipResult(title: fallback, isValid: true, isUnlockMatch: unlockMatch)
    }

    // MARK: - 合法性校验与化简

    private static func validateGender(chain: [KinshipRelation], userGender: UserGender) -> String? {
        var currentIsMale = (userGender == .male)
        for relation in chain {
            if relation == .husband && currentIsMale {
                return "关系不成立"
            }
            if relation == .wife && !currentIsMale {
                return "关系不成立"
            }
            currentIsMale = relation.isMale
        }
        return nil
    }

    /// 化简等价链条（如 爸爸的老婆 -> 妈妈，老公的老婆 -> 自己，父母的配偶等）。
    static func normalize(_ chain: [KinshipRelation]) -> [KinshipRelation] {
        var stack: [KinshipRelation] = []
        for item in chain {
            if let last = stack.last {
                switch (last, item) {
                case (.father, .wife):
                    stack[stack.count - 1] = .mother
                    continue
                case (.mother, .husband):
                    stack[stack.count - 1] = .father
                    continue
                case (.husband, .wife), (.wife, .husband):
                    stack.removeLast()
                    continue
                case (.son, .mother), (.daughter, .mother):
                    // 子女的妈妈（若当前是男性视角则为老婆）
                    stack.removeLast()
                    stack.append(.wife)
                    continue
                case (.son, .father), (.daughter, .father):
                    stack.removeLast()
                    stack.append(.husband)
                    continue
                default:
                    break
                }
            }
            stack.append(item)
        }
        return stack
    }

    private static func genderedLookup(key: String, userGender: UserGender) -> String? {
        switch key {
        case "f,s", "m,s":
            return userGender == .male ? "我 / 兄弟" : "哥哥 / 弟弟"
        case "f,d", "m,d":
            return userGender == .female ? "我 / 姐妹" : "姐姐 / 妹妹"
        case "h,s", "w,s":
            return "儿子"
        case "h,d", "w,d":
            return "女儿"
        case "ob,w", "lb,w":
            return key.hasPrefix("ob") ? "嫂子" : "弟妹"
        case "os,h", "ls,h":
            return key.hasPrefix("os") ? "姐夫" : "妹夫"
        default:
            return nil
        }
    }

    private static func fallbackTitle(for chain: [KinshipRelation]) -> String {
        if chain.count >= 4 {
            let prefix = chain.dropLast()
            let prefixKey = prefix.map(\.rawValue).joined(separator: ",")
            if let base = relationTable[prefixKey], let last = chain.last {
                return "\(base)的\(last.displayName)"
            }
        }
        return chain.map(\.displayName).joined(separator: "的")
    }

    // MARK: - 中文亲戚称呼表

    private static let relationTable: [String: String] = [
        // 1 跳
        "f": "爸爸",
        "m": "妈妈",
        "h": "老公",
        "w": "老婆",
        "ob": "哥哥",
        "lb": "弟弟",
        "os": "姐姐",
        "ls": "妹妹",
        "s": "儿子",
        "d": "女儿",

        // 2 跳 - 祖辈 / 外祖辈
        "f,f": "爷爷",
        "f,m": "奶奶",
        "m,f": "姥爷",
        "m,m": "姥姥",

        // 2 跳 - 父辈旁系
        "f,ob": "伯父",
        "f,lb": "叔叔",
        "f,os": "姑姑",
        "f,ls": "姑姑",
        "m,ob": "舅舅",
        "m,lb": "舅舅",
        "m,os": "姨妈",
        "m,ls": "小姨",

        // 2 跳 - 配偶家庭
        "h,f": "公公",
        "h,m": "婆婆",
        "w,f": "岳父",
        "w,m": "岳母",
        "h,ob": "大伯子",
        "h,lb": "小叔子",
        "h,os": "大姑子",
        "h,ls": "小姑子",
        "w,ob": "大舅子",
        "w,lb": "小舅子",
        "w,os": "大姨子",
        "w,ls": "小姨子",

        // 2 跳 - 同辈及配偶
        "ob,ob": "哥哥",
        "ob,lb": "哥哥 / 弟弟",
        "lb,ob": "哥哥 / 弟弟",
        "lb,lb": "弟弟",
        "os,os": "姐姐",
        "os,ls": "姐姐 / 妹妹",
        "ls,os": "姐姐 / 妹妹",
        "ls,ls": "妹妹",

        // 2 跳 - 晚辈
        "ob,s": "侄子",
        "ob,d": "侄女",
        "lb,s": "侄子",
        "lb,d": "侄女",
        "os,s": "外甥",
        "os,d": "外甥女",
        "ls,s": "外甥",
        "ls,d": "外甥女",
        "s,s": "孙子",
        "s,d": "孙女",
        "d,s": "外孙",
        "d,d": "外孙女",
        "s,w": "儿媳",
        "d,h": "女婿",

        // 3 跳 - 曾祖辈 / 祖辈旁系（含「姥姥的弟弟」）
        "f,f,f": "曾祖父",
        "f,f,m": "曾祖母",
        "f,m,f": "曾外祖父",
        "f,m,m": "曾外祖母",
        "m,f,f": "外曾祖父",
        "m,f,m": "外曾祖母",
        "m,m,f": "外曾外祖父",
        "m,m,m": "外曾外祖母",

        "f,f,ob": "伯祖父",
        "f,f,lb": "叔祖父",
        "f,f,os": "姑奶奶",
        "f,f,ls": "姑奶奶",
        "f,m,ob": "舅爷爷",
        "f,m,lb": "舅爷爷",
        "f,m,os": "姨奶奶",
        "f,m,ls": "姨奶奶",

        "m,f,ob": "伯姥爷",
        "m,f,lb": "叔姥爷",
        "m,f,os": "姑姥姥",
        "m,f,ls": "姑姥姥",
        "m,m,ob": "舅姥爷",
        "m,m,lb": "舅姥爷",
        "m,m,os": "姨姥姥",
        "m,m,ls": "姨姥姥",

        // 3 跳 - 叔伯姑舅姨的配偶与子女
        "f,ob,w": "伯母",
        "f,lb,w": "婶婶",
        "f,os,h": "姑父",
        "f,ls,h": "姑父",
        "m,ob,w": "舅妈",
        "m,lb,w": "舅妈",
        "m,os,h": "姨父",
        "m,ls,h": "姨父",

        "f,ob,s": "堂哥 / 堂弟",
        "f,ob,d": "堂姐 / 堂妹",
        "f,lb,s": "堂哥 / 堂弟",
        "f,lb,d": "堂姐 / 堂妹",
        "f,os,s": "表哥 / 表弟",
        "f,os,d": "表姐 / 表妹",
        "f,ls,s": "表哥 / 表弟",
        "f,ls,d": "表姐 / 表妹",

        "m,ob,s": "表哥 / 表弟",
        "m,ob,d": "表姐 / 表妹",
        "m,lb,s": "表哥 / 表弟",
        "m,lb,d": "表姐 / 表妹",
        "m,os,s": "表哥 / 表弟",
        "m,os,d": "表姐 / 表妹",
        "m,ls,s": "表哥 / 表弟",
        "m,ls,d": "表姐 / 表妹",

        // 3 跳 - 曾孙辈
        "s,s,s": "曾孙",
        "s,s,d": "曾孙女",
        "s,d,s": "外曾孙",
        "s,d,d": "外曾孙女",
        "d,s,s": "外曾孙",
        "d,s,d": "外曾孙女",
        "d,d,s": "外曾孙",
        "d,d,d": "外曾孙女"
    ]
}
