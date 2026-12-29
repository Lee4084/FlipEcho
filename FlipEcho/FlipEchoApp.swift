//
//  FlipEchoApp.swift
//  FlipEcho
//
//  Created by mac on 2026/12/28.
//

import SwiftUI

@main
struct FlipEchoApp: App {
    @StateObject private var game = Game()
    var body: some Scene {
        WindowGroup {
            ContentView(game:game)
        }
    }
}
