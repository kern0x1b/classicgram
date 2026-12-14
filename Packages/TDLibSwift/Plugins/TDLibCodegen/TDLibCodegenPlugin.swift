import Foundation
import PackagePlugin

@main
struct TDLibCodegenPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
        let tool = try context.tool(named: "tl2swift")
        let schema = context.package.directoryURL
            .appending(components: "..", "..", "tdlib", "td_api.tl")
        let output = context.pluginWorkDirectoryURL.appending(component: "TDLibTypes.swift")
        return [
            .buildCommand(
                displayName: "Generate TDLib Swift types from td_api.tl",
                executable: tool.url,
                arguments: [schema.path(percentEncoded: false), output.path(percentEncoded: false)],
                inputFiles: [schema],
                outputFiles: [output]
            ),
        ]
    }
}
