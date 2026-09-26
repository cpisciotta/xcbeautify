//
// XCBeautifier.swift
//
// Copyright (c) 2026 Charles Pisciotta and other contributors
// Licensed under MIT License
//
// See https://github.com/cpisciotta/xcbeautify/blob/main/LICENSE for license information
//

import Foundation

/// The result of processing a single log line through `XCBeautifier`.
package struct FormattingResult {
    /// The matched capture group, or `nil` for preserved raw lines and compiler-note context.
    package let captureGroup: (any CaptureGroup)?
    /// The output type used for routing (e.g. through `OutputHandler`).
    package let outputType: OutputType
    /// The formatted string, or `nil` when the renderer has no output for a recognized group.
    /// For preserved-unbeautified lines this is the original raw line.
    package let formatted: String?
}

/// The single type responsible for formatting output.
public struct XCBeautifier {
    private let parser = Parser()
    private let compilerNoteContext = CompilerNoteContext()
    private let formatter: Formatter
    private let preserveUnbeautifiedLines: Bool

    /// Creates an `XCBeautifier` instance.
    /// - Parameters:
    ///   - colored: Indicates if `XCBeautifier` should color its formatted output.
    ///   - renderer: Indicates the context, such as Terminal and GitHub Actions, where `XCBeautifier` is used.
    ///   - preserveUnbeautifiedLines: Indicates if `XCBeautifier` should preserve unrecognized output.
    ///   - additionalLines: A closure that provides `XCBeautifier` the subsequent console output when needed (i.e. multi-line output).
    public init(
        colored: Bool,
        renderer: Renderer,
        preserveUnbeautifiedLines: Bool,
        additionalLines: @escaping () -> String?
    ) {
        formatter = Formatter(
            colored: colored,
            renderer: renderer,
            additionalLines: additionalLines
        )

        self.preserveUnbeautifiedLines = preserveUnbeautifiedLines
    }

    /// Formats `xcodebuild` console output.
    /// - Parameter line: The raw `xcodebuild` output.
    /// - Returns: The formatted output. Unrecognized lines are retained only as compiler-note context or when `preserveUnbeautifiedLines` is `true`.
    public func format(line: String) -> String? {
        process(line: line)?.formatted
    }

    /// Processes a single raw log line and returns a `FormattingResult` for routing and reporting.
    /// - Parameter line: The raw `xcodebuild` or `swift` output line.
    /// - Returns: A `FormattingResult` for recognized lines, compiler-note context, or preserved raw lines; `nil` otherwise.
    package func process(line: String) -> FormattingResult? {
        let captureGroup = parser.parse(line: line)
        if compilerNoteContext.preserve(line: line, captureGroup: captureGroup) {
            return FormattingResult(captureGroup: nil, outputType: compilerNoteContext.outputType, formatted: line)
        }
        guard let captureGroup else {
            guard preserveUnbeautifiedLines else { return nil }
            return FormattingResult(captureGroup: nil, outputType: .undefined, formatted: line)
        }

        return FormattingResult(
            captureGroup: captureGroup,
            outputType: captureGroup is CompileNoteCaptureGroup ? compilerNoteContext.outputType : captureGroup.outputType,
            formatted: formatter.format(captureGroup: captureGroup)
        )
    }
}

/// Retains a compiler note's source and cursor without reading ahead into the next diagnostic.
private final class CompilerNoteContext {
    private enum NextLine {
        case source
        case cursor
    }

    private var nextLine: NextLine?
    private(set) var outputType: OutputType = .task

    func preserve(line: String, captureGroup: (any CaptureGroup)?) -> Bool {
        if captureGroup is CompileNoteCaptureGroup {
            nextLine = .source
            return false
        }

        let expected = nextLine
        nextLine = nil
        switch expected {
        case .source where captureGroup == nil && !line.trimmingCharacters(in: .whitespaces).isEmpty:
            nextLine = .cursor
            return true
        case .source where captureGroup is CursorCaptureGroup,
             .cursor where captureGroup is CursorCaptureGroup:
            return true
        default:
            if captureGroup is CompileWarningCaptureGroup || captureGroup is CompileErrorCaptureGroup {
                outputType = captureGroup?.outputType ?? .task
            } else {
                outputType = .task
            }
            return false
        }
    }
}
