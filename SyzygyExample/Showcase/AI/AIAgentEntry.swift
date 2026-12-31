import SwiftUI
import SyzygyAI
import syzygy_ui_ios

@Observable
final class AgentShowcase {
    var approves = true
    private(set) var text = "Not run yet"

    func run() async {
        let approves = approves
        let agent: any AgentProtocol = Agent(provider: FakeLLMProvider(delayMs: 0), model: "demo") { _ in approves }
        do {
            let request = AgentRequest(input: "dark mode, please", tools: [Self.themeTool], maxSteps: 3)
            text = describe(try await agent.run(request))
        } catch {
            text = (error as? AIError)?.message ?? "The agent failed."
        }
    }

    private static let themeTool: AgentTool = {
        let choices: JSONArray = [.string("dark"), .string("light")]
        let theme: JSONObject = ["type": .string("string"), "enum": .array(choices)]
        let schema: ToolSchema = [
            "type": .string("object"),
            "properties": .object(["theme": JSONValue.object(theme)])
        ]
        return AgentTool(
            definition: ToolDefinition(name: "set_theme", description: "Pretends to set a theme", inputSchema: schema),
            requiresApproval: true
        ) { (input: ToolInput) in
            ToolResult(output: "The theme would be \(input["theme"]?.stringValue ?? "unchanged").")
        }
    }()

    private func describe(_ result: AgentResult) -> String {
        let steps = result.steps.map { (step: AgentStep) in
            let status: AgentStepStatus = step.status
            return "Tool \(step.toolCall.name): \(status.rawValue). \(step.result.output)"
        }
        let reason: AgentStopReason = result.stopReason
        return (steps + ["Answer: \(result.finalAnswer)", "Stopped: \(reason.rawValue)"]).joined(separator: "\n")
    }
}

struct AIAgentEntry: ShowcaseItem {
    static let title = "Agent"
    static let detail = "Agent, AgentRequest, AgentTool, AgentStep and AgentResult: asks the model, runs the tools it "
        + "wants if you approve, and asks again until there is an answer."

    @State private var demo = AgentShowcase()

    var content: some View {
        PrimaryButton("Run the agent") { Task { await demo.run() } }
        ToggleSwitch(label: "Approve the tool", isOn: $demo.approves)
        ResultText(demo.text)
    }
}
