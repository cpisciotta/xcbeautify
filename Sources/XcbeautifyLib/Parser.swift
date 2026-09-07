//
// Parser.swift
//
// Copyright (c) 2026 Charles Pisciotta and other contributors
// Licensed under MIT License
//
// See https://github.com/cpisciotta/xcbeautify/blob/main/LICENSE for license information
//

import Foundation

/// Maps raw `xcodebuild` output to a `CaptureGroup`.
package final class Parser {
    private static let zeroWidthSpace = "\u{200B}"

    private lazy var captureGroupTypes: [any CaptureGroup.Type] = [
        // START SORT
        AggregateTargetCaptureGroup.self,
        AnalyzeCaptureGroup.self,
        AnalyzeTargetCaptureGroup.self,
        BuildTargetCaptureGroup.self,
        CheckDependenciesCaptureGroup.self,
        CheckDependenciesErrorsCaptureGroup.self,
        ClangErrorCaptureGroup.self,
        CleanRemoveCaptureGroup.self,
        CleanTargetCaptureGroup.self,
        CodesignCaptureGroup.self,
        CodesignFrameworkCaptureGroup.self,
        CompilationResultCaptureGroup.self,
        CompileAssetCatalogCaptureGroup.self,
        CompileCaptureGroup.self,
        CompileCommandCaptureGroup.self,
        CompileErrorCaptureGroup.self,
        CompileStoryboardCaptureGroup.self,
        CompileWarningCaptureGroup.self,
        CompileXCStringsCaptureGroup.self,
        CompileXibCaptureGroup.self,
        CopyFilesCaptureGroup.self,
        CopyHeaderCaptureGroup.self,
        CopyPlistCaptureGroup.self,
        CopyStringsCaptureGroup.self,
        CpresourceCaptureGroup.self,
        CreateBuildDirectoryCaptureGroup.self,
        CreateUniversalBinaryCaptureGroup.self,
        CursorCaptureGroup.self,
        DataModelCodegenCaptureGroup.self,
        DetectedEncodingCaptureGroup.self,
        DuplicateLocalizedStringKeyCaptureGroup.self,
        EmitSwiftModuleCaptureGroup.self,
        ExecutedWithoutSkippedCaptureGroup.self,
        ExecutedWithSkippedCaptureGroup.self,
        ExplicitDependencyCaptureGroup.self,
        ExtractAppIntentsMetadataCaptureGroup.self,
        FailingTestCaptureGroup.self,
        FatalErrorCaptureGroup.self,
        FatalErrorWithFilePathCaptureGroup.self,
        FileMissingErrorCaptureGroup.self,
        GenerateAssetSymbolsCaptureGroup.self,
        GenerateCoverageDataCaptureGroup.self,
        GeneratedCoverageReportCaptureGroup.self,
        GenerateDSYMCaptureGroup.self,
        GenericWarningCaptureGroup.self,
        LDErrorCaptureGroup.self,
        LDWarningCaptureGroup.self,
        LibtoolCaptureGroup.self,
        LinkerDuplicateSymbolsCaptureGroup.self,
        LinkerUndefinedSymbolLocationCaptureGroup.self,
        LinkerUndefinedSymbolsCaptureGroup.self,
        LinkingCaptureGroup.self,
        MkDirCaptureGroup.self,
        ModuleIncludesErrorCaptureGroup.self,
        NoCertificateCaptureGroup.self,
        NonPCHClangCommandCaptureGroup.self,
        NoteCaptureGroup.self,
        PackageCheckingOutCaptureGroup.self,
        PackageFetchingCaptureGroup.self,
        PackageGraphResolvedItemCaptureGroup.self,
        PackageGraphResolvingEndedCaptureGroup.self,
        PackageGraphResolvingStartCaptureGroup.self,
        PackageUpdatingCaptureGroup.self,
        ParallelTestCaseAppKitPassedCaptureGroup.self,
        ParallelTestCaseFailedCaptureGroup.self,
        ParallelTestCasePassedCaptureGroup.self,
        ParallelTestCaseSkippedCaptureGroup.self,
        ParallelTestingFailedCaptureGroup.self,
        ParallelTestingPassedCaptureGroup.self,
        ParallelTestingStartedCaptureGroup.self,
        ParallelTestSuiteStartedCaptureGroup.self,
        PbxcpCaptureGroup.self,
        PhaseScriptExecutionCaptureGroup.self,
        PhaseSuccessCaptureGroup.self,
        PodsErrorCaptureGroup.self,
        PrecompileModuleCaptureGroup.self,
        PreprocessCaptureGroup.self,
        ProcessInfoPlistCaptureGroup.self,
        ProcessPchCaptureGroup.self,
        ProcessPchCommandCaptureGroup.self,
        ProvisioningProfileRequiredCaptureGroup.self,
        RegisterExecutionPolicyExceptionCaptureGroup.self,
        RestartingTestCaptureGroup.self,
        ScanDependenciesCaptureGroup.self,
        ShellCommandCaptureGroup.self,
        SigningCaptureGroup.self,
        SwiftCompileCaptureGroup.self,
        SwiftCompilingCaptureGroup.self,
        SwiftDriverCompilationRequirementsCaptureGroup.self,
        SwiftDriverCompilationTarget.self,
        SwiftDriverJobDiscoveryCompilingCaptureGroup.self,
        SwiftDriverJobDiscoveryEmittingModuleCaptureGroup.self,
        SwiftDriverTargetCaptureGroup.self,
        SwiftEmitModuleCaptureGroup.self,
        SwiftMergeGeneratedHeadersCaptureGroup.self,
        SwiftTestingIssueArgumentCaptureGroup.self,
        SwiftTestingIssueCaptureGroup.self,
        SwiftTestingPassingArgumentCaptureGroup.self,
        SwiftTestingRunCompletionCaptureGroup.self,
        SwiftTestingRunFailedCaptureGroup.self,
        SwiftTestingRunStartedCaptureGroup.self,
        SwiftTestingSuiteFailedCaptureGroup.self,
        SwiftTestingSuitePassedCaptureGroup.self,
        SwiftTestingSuiteStartedCaptureGroup.self,
        SwiftTestingTestFailedCaptureGroup.self,
        SwiftTestingTestPassedCaptureGroup.self,
        SwiftTestingTestSkippedCaptureGroup.self,
        SwiftTestingTestSkippedReasonCaptureGroup.self,
        SwiftTestingTestStartedCaptureGroup.self,
        SymbolReferencedFromCaptureGroup.self,
        SymLinkCaptureGroup.self,
        TestCaseMeasuredCaptureGroup.self,
        TestCasePassedCaptureGroup.self,
        TestCaseSkippedCaptureGroup.self,
        TestCaseStartedCaptureGroup.self,
        TestingStartedCaptureGroup.self,
        TestSessionResultsCaptureGroup.self,
        TestsRunCompletionCaptureGroup.self,
        TestSuiteAllTestsFailedCaptureGroup.self,
        TestSuiteAllTestsPassedCaptureGroup.self,
        TestSuiteStartedCaptureGroup.self,
        TIFFutilCaptureGroup.self,
        TouchCaptureGroup.self,
        UIFailingTestCaptureGroup.self,
        UndefinedSymbolLocationCaptureGroup.self,
        ValidateCaptureGroup.self,
        ValidateEmbeddedBinaryCaptureGroup.self,
        WillNotBeCodeSignedCaptureGroup.self,
        WriteAuxiliaryFileCaptureGroup.self,
        WriteFileCaptureGroup.self,
        XcodebuildErrorCaptureGroup.self,
        // END SORT
    ]

    #if DEBUG
    func __for_test__captureGroupTypes() -> [any CaptureGroup.Type] {
        captureGroupTypes
    }
    #endif

    // MARK: - Init

    package init() { }

    /// Maps raw `xcodebuild` output to a `CaptureGroup`.
    /// - Parameter line: The raw `xcodebuild` output.
    /// - Returns: The `CaptureGroup` if `line` is recognized. Otherwise, `nil`.
    package func parse(line: String) -> (any CaptureGroup)? {
        if line.isEmpty {
            return nil
        }

        // Swift Testing prefixes a line with a zero-width space (U+200B) when the line is written
        // while other tests are still running, which is always the case for the completion line of
        // a parameterised test: its argument cases run concurrently.
        //
        // Every Swift Testing pattern here is anchored `^[^ ] +`, meaning "the status symbol, then
        // a space". A leading U+200B is matched by `[^ ]` instead of the symbol, the following
        // `+` then finds the symbol rather than a space, and the line matches nothing at all. With
        // `preserveUnbeautifiedLines` disabled it is dropped, so a passing `@Test(arguments:)`
        // produces no output whatsoever, and a failing one loses its result line.
        //
        // Stripping here rather than in each pattern keeps the capture groups reading as the
        // documented Swift Testing output, and leaves unrecognized lines untouched for callers
        // that preserve them.
        let line = line.hasPrefix(Self.zeroWidthSpace)
            ? String(line.drop { $0 == Character(Self.zeroWidthSpace) })
            : line

        for (index, captureGroupType) in captureGroupTypes.enumerated() {
            guard let groups = captureGroupType.regex.captureGroups(for: line) else { continue }

            guard let captureGroup = captureGroupType.init(groups: groups) else {
                assertionFailure()
                return nil
            }

            // Move found parser to the top, so next time it will be checked first
            captureGroupTypes.insert(captureGroupTypes.remove(at: index), at: 0)

            return captureGroup
        }

        return nil
    }
}
