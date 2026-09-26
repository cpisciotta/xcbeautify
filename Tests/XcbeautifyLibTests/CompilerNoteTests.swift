//
// CompilerNoteTests.swift
//
// Copyright (c) 2026 Charles Pisciotta and other contributors
// Licensed under MIT License
//
// See https://github.com/cpisciotta/xcbeautify/blob/main/LICENSE for license information
//

import Testing
@testable import XcbeautifyLib

struct CompilerNoteTests {
    @Test(arguments: [Renderer.terminal, .gitHubActions, .azureDevOpsPipelines, .teamcity])
    func warningWithCompilerNote(renderer: Renderer) {
        var input = [
            "/path/to/file.swift:20:10: warning: capture of 'transaction' with non-sendable type 'Transaction' in a `@Sendable` closure",
            "              withTransaction(transaction) {",
            "                              ^",
            "SwiftUI.Transaction:2:23: note: struct 'Transaction' does not conform to the 'Sendable' protocol",
            "@frozen public struct Transaction {",
            "                      ^",
            "Touch /path/to/App.app (in target 'App' from project 'App')",
        ]
        let beautifier = XCBeautifier(colored: false, renderer: renderer, preserveUnbeautifiedLines: false) {
            input.isEmpty ? nil : input.removeFirst()
        }
        var output: [String] = []
        while !input.isEmpty {
            if let formatted = beautifier.format(line: input.removeFirst()) {
                output.append(formatted)
            }
        }
        let joined = output.joined(separator: "\n")
        #expect(joined.contains("struct 'Transaction' does not conform to the 'Sendable' protocol"))
        #expect(joined.contains("@frozen public struct Transaction {"))
        #expect(joined.contains("                      ^"))
        #expect(joined.contains("Touching App.app"))
    }

    @Test func noteWithoutSourceDoesNotConsumeNextDiagnostic() throws {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: "/tmp/File.swift:3:1: note: add an annotation") != nil)
        let warning = try #require(beautifier.format(line: "/tmp/File.swift:5:1: warning: another warning"))
        #expect(warning.contains("another warning"))
        #expect(beautifier.format(line: "unrelated output") == nil)
    }

    @Test(arguments: ["SwiftUI.Transaction:2:23", "/tmp/My File.swift:42", "C:\\Source\\File.swift:8:4"])
    func capturesLocation(location: String) throws {
        let group = try #require(Parser().parse(line: "\(location): note: declared here") as? CompileNoteCaptureGroup)
        #expect(group.filePath == location)
        #expect(group.reason == "declared here")
    }

    @Test func consecutiveNotesAndEndOfFile() {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) {
            Issue.record("Compiler notes must not read ahead")
            return nil
        }
        #expect(beautifier.format(line: "Module.Type:2:3: note: first note") == "Module.Type:2:3: note: first note")
        #expect(beautifier.format(line: "Module.Type:4:5: note: second note") == "Module.Type:4:5: note: second note")
        #expect(beautifier.format(line: "struct Type {") == "struct Type {")
        #expect(beautifier.format(line: "    ^~~~") == "    ^~~~")
        #expect(beautifier.format(line: "unrelated output") == nil)
        #expect(beautifier.format(line: "Module.Type:6:1: note: final note") != nil)
    }

    @Test func missingCursorDoesNotPreserveUnrelatedOutput() {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: "/tmp/File.swift:1:1: note: declared here") != nil)
        #expect(beautifier.format(line: "let value = 1") == "let value = 1")
        #expect(beautifier.format(line: "unrelated output") == nil)
        #expect(beautifier.format(line: "    ^") == nil)
    }

    @Test func noteWithoutSourceDoesNotConsumeBuildEvent() throws {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: "/tmp/File.swift:1:1: note: declared here") != nil)
        let build = try #require(beautifier.format(line: "Touch /path/to/App.app (in target 'App' from project 'App')"))
        #expect(build.contains("Touching App.app"))
        #expect(beautifier.format(line: "unrelated output") == nil)
    }

    @Test func genericNoteDoesNotEnableSourceContext() {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: "note: Building targets in dependency order") == "note: Building targets in dependency order")
        #expect(beautifier.format(line: "unrelated output") == nil)
    }

    @Test func blankLineEndsContext() {
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: "/tmp/File.swift:1:1: note: declared here") != nil)
        #expect(beautifier.format(line: " ") == nil)
        #expect(beautifier.format(line: "unrelated output") == nil)
    }

    @Test(arguments: ["warning", "error"], [false, true])
    func diagnosticNotesRespectQuietMode(severity: String, quieter: Bool) throws {
        var output: [String] = []
        let handler = OutputHandler(quiet: true, quieter: quieter) { output.append($0) }
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        for line in [
            "/tmp/File.swift:1:1: \(severity): diagnostic",
            "/tmp/File.swift:2:1: note: declared here",
            "let value = 1",
            "    ^",
            "/tmp/File.swift:3:1: note: another note",
            "let other = 2",
            "    ^",
        ] {
            let result = try #require(beautifier.process(line: line))
            handler.write(result.outputType, result.formatted)
        }
        if quieter, severity == "warning" {
            #expect(output.isEmpty)
            let result = try #require(beautifier.process(line: "/tmp/File.swift:9:1: error: later error"))
            handler.write(result.outputType, result.formatted)
            #expect(output.count == 1)
        } else {
            #expect(output.count == 7)
            #expect(output[1].contains("declared here"))
            #expect(output[2] == "let value = 1")
            #expect(output[3] == "    ^")
            #expect(output[4].contains("another note"))
        }
    }

    @Test func detectedEncodingRemainsSuppressed() {
        let line = "/tmp/Localizable.strings:1:1: note: detected encoding of input file as Unicode (UTF-8) (in target 'App' from project 'App')"
        #expect(CompileNoteCaptureGroup.regex.captureGroups(for: line) == nil)
        #expect(Parser().parse(line: line) is DetectedEncodingCaptureGroup)
        let beautifier = XCBeautifier(colored: false, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        #expect(beautifier.format(line: line) == nil)
        #expect(beautifier.format(line: "unrelated output") == nil)
    }

    @Test func coloredNotePreservesLocation() throws {
        let beautifier = XCBeautifier(colored: true, renderer: .terminal, preserveUnbeautifiedLines: false) { nil }
        let output = try #require(beautifier.format(line: "/tmp/File.swift:1:2: note: declared here"))
        #expect(output.hasPrefix("/tmp/File.swift:1:2: "))
        #expect(output.contains("note: ".bold().cyan()))
        #expect(output.hasSuffix("declared here"))
    }
}
