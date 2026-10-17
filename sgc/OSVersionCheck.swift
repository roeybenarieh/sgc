//
//  OSVersionCheck.swift
//  sgc
//

import Foundation

/// Clang's runtime check behind `@available` in inline UIKit code. The xtool link does not bring in the
/// compiler runtime that normally defines it, so it is provided here, answering from the device's real OS version.
@_cdecl("__isPlatformVersionAtLeast")
public func isPlatformVersionAtLeast(_ platform: UInt32, _ major: UInt32, _ minor: UInt32, _ patch: UInt32) -> Int32 {
    ProcessInfo.processInfo.isOperatingSystemAtLeast(
        OperatingSystemVersion(majorVersion: Int(major), minorVersion: Int(minor), patchVersion: Int(patch))) ? 1 : 0
}
