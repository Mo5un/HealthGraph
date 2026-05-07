import SwiftUI

class AIChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isLoading = false
    @Published var inputText = ""

    struct ChatMessage: Identifiable {
        let id = UUID()
        let content: String
        let isUser: Bool
        let timestamp: Date = Date()
    }

    init() {
        messages.append(
            ChatMessage(
                content:
                    "您好！我是您的AI健康助手。我可以帮您解读健康数据、回答健康问题，为您和家人提供健康建议。\n\n请注意，我的建议仅供参考，如有严重症状请及时就医。",
                isUser: false
            ))
    }

    func sendMessage(_ member: FamilyMember? = nil, metrics: [HealthMetric] = []) {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        let userMessage = inputText
        inputText = ""
        messages.append(ChatMessage(content: userMessage, isUser: true))
        isLoading = true

        var context = ""
        if let member = member {
            context += "用户信息：\(member.name)，\(member.age)岁，\(member.gender.rawValue)\n"
            if let bp = metrics.filter({ $0.type == .bloodPressure }).sorted(by: { $0.date > $1.date })
                .first
            {
                context += "最近血压：\(bp.displayValue) mmHg\n"
            }
            if let bs = metrics.filter({ $0.type == .bloodSugar }).sorted(by: { $0.date > $1.date })
                .first
            {
                context += "最近血糖：\(bs.displayValue) mmol/L\n"
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self else { return }
            self.isLoading = false
            let response = self.generateResponse(for: userMessage, context: context)
            self.messages.append(ChatMessage(content: response, isUser: false))
        }
    }

    private func generateResponse(for question: String, context: String) -> String {
        let q = question.lowercased()

        if q.contains("血压") && (q.contains("高") || q.contains("偏高") || q.contains("升高")) {
            return
                "血压偏高需要注意以下几点：\n\n1. 减少盐分摄入，建议每日食盐不超过5g\n2. 坚持规律运动，如散步、游泳、太极拳\n3. 控制体重，保持健康BMI\n4. 戒烟限酒，减少咖啡因摄入\n5. 保持良好心态，避免情绪激动\n6. 遵医嘱按时服药，不可随意停药\n\n⚠️ 如果收缩压超过180mmHg，或伴有头痛、视物模糊、胸痛等症状，请立即就医或拨打120。"
        }

        if q.contains("血压") && (q.contains("低") || q.contains("偏低")) {
            return
                "血压偏低（低血压）的注意事项：\n\n1. 多补充水分和盐分\n2. 避免长时间站立，变换体位要缓慢\n3. 穿弹力袜改善下肢血液循环\n4. 避免高温环境和剧烈运动\n5. 少量多餐，避免饭后血压下降\n\n⚠️ 如出现头晕、晕厥、视物模糊等症状，请及时就医。"
        }

        if q.contains("血糖") && (q.contains("高") || q.contains("偏高")) {
            return
                "血糖偏高的注意事项：\n\n1. 控制碳水化合物摄入，选择低GI食物\n2. 少吃精制糖、甜食、含糖饮料\n3. 增加膳食纤维，多吃蔬菜\n4. 规律运动，餐后30分钟散步有助降糖\n5. 定期监测血糖，建立血糖日记\n6. 保持规律作息，避免熬夜\n\n⚠️ 如空腹血糖持续超过7.0 mmol/L，或餐后2小时血糖超过11.1 mmol/L，请咨询专业医生排除糖尿病。"
        }

        if q.contains("转氨酶") || q.contains("alt") || q.contains("ast") || q.contains("肝功") {
            return
                "谷丙转氨酶（ALT）是肝功能的重要指标，正常参考值7-56 U/L。\n\n偏高时需注意：\n1. 严格戒酒，减轻肝脏负担\n2. 避免服用未经医生许可的药物\n3. 保证充足休息，避免熬夜\n4. 清淡饮食，少油腻、高脂肪食物\n5. 避免剧烈运动（运动也可引起一过性升高）\n\n⚠️ 如ALT持续超过正常值3倍以上，或伴有黄疸、腹痛、乏力，请尽快就医检查。"
        }

        if q.contains("胆固醇") || q.contains("血脂") {
            return
                "血脂偏高（高胆固醇）的管理建议：\n\n1. 减少饱和脂肪摄入，少吃动物内脏、肥肉\n2. 增加不饱和脂肪酸，适量吃坚果、深海鱼\n3. 多吃富含膳食纤维的食物（燕麦、豆类）\n4. 规律有氧运动，每周至少150分钟\n5. 戒烟，控制饮酒\n6. 必要时遵医嘱服用他汀类药物\n\n⚠️ 总胆固醇超过5.2 mmol/L或LDL-C超过3.4 mmol/L，建议就医评估心血管风险。"
        }

        if q.contains("尿酸") || q.contains("痛风") {
            return
                "尿酸偏高（高尿酸血症）的注意事项：\n\n1. 多饮水，每日2000ml以上，促进尿酸排泄\n2. 避免高嘌呤食物：动物内脏、海鲜、啤酒\n3. 控制果糖摄入，减少含糖饮料\n4. 避免剧烈运动，防止乳酸堆积影响尿酸排泄\n5. 控制体重\n\n⚠️ 尿酸超过420 μmol/L，尤其伴有关节红肿热痛时，请及时就医，痛风发作期需专科治疗。"
        }

        if q.contains("用药") || q.contains("药物") || q.contains("吃药") {
            return
                "关于药物使用的重要提示：\n\n1. 严格按照医生处方和说明书服药\n2. 不同药物可能存在相互作用，请告知医生您正在服用的所有药物\n3. 不可随意停药或更改剂量\n4. 漏服药物后，根据距下次服药时间决定是否补服\n5. 注意药物的储存条件（避光、防潮、冷藏等）\n\n⚠️ 如出现药物不良反应（皮疹、呼吸困难、严重胃肠不适等），请立即停药并就医。关于具体药物配伍问题，请务必咨询医生或药剂师。"
        }

        if q.contains("化验单") || q.contains("报告") || q.contains("检查结果") {
            return
                "您可以将化验报告图片上传到「档案」页面，AI会自动识别关键指标。\n\n查看化验单时，请注意：\n1. 标注H（High）表示偏高，L（Low）表示偏低\n2. 参考范围因年龄、性别、实验室不同会有差异\n3. 单次异常不一定说明问题，需结合临床症状\n4. 多项指标同时异常时需特别重视\n\n如有具体指标需要解读，请直接告诉我指标名称和数值，我来帮您分析。"
        }

        if q.contains("体重") || q.contains("减肥") || q.contains("减重") {
            return
                "健康体重管理建议：\n\n1. 计算目标BMI（18.5-23.9为正常范围）\n2. 均衡饮食，控制总热量，但不要过度节食\n3. 增加蛋白质摄入，减少精制碳水\n4. 规律有氧运动结合力量训练\n5. 保证充足睡眠（睡眠不足影响代谢）\n6. 记录饮食和运动，保持持续监控\n\n⚠️ 健康的减重速度为每周0.5-1kg，切勿追求快速减肥。如有特殊疾病，请在医生指导下进行体重管理。"
        }

        if q.contains("心率") || q.contains("心跳") {
            return
                "关于心率的参考信息：\n\n正常静息心率：60-100次/分\n• 运动员可低至40-60次/分（属正常）\n• 心率<60次/分（心动过缓）\n• 心率>100次/分（心动过速）\n\n注意事项：\n1. 情绪激动、运动后心率会暂时升高，属正常\n2. 发热时心率也会加快\n3. 心率不规则（心律不齐）需引起重视\n\n⚠️ 如出现心悸、胸闷、心跳骤然加速或减慢，请及时就医进行心电图检查。"
        }

        // Generic response
        return
            "感谢您的提问！关于「\(question)」，以下是一些健康建议：\n\n1. 保持规律的作息时间，保证7-8小时优质睡眠\n2. 均衡饮食，减少加工食品和高盐高糖食物\n3. 适量运动，每周至少150分钟中等强度有氧运动\n4. 定期体检，及时了解自己的健康状况\n5. 保持积极心态，避免长期精神压力\n\n如果您有具体的健康指标或症状想了解，请详细描述，我来为您提供更针对性的建议。\n\n⚠️ 请记住，我的建议仅供参考，不能替代专业医疗诊断，如有不适请及时就医。"
    }
}
