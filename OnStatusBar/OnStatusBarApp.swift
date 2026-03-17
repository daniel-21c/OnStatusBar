//
//  OnStatusBarApp.swift
//  OnStatusBar
//
//  Created by DOHWAN CHOI on 3/17/26.
//

import SwiftUI
import Foundation
import Combine
import Darwin

@main
struct StatusBarApp: App {
    @StateObject private var monitor = MemoryMonitor()
    var body: some Scene {
        MenuBarExtra {
            VStack {
                Text("메모리 사용량")
                    .font(.headline)
                Divider()
                // 드롭다운 메뉴에도 퍼센트 표시 추가
                Text(String(format: "사용 중: %.2f GB (%.1f%%)", monitor.usedMemory, monitor.usedPercentage))
                Text(String(format: "전체: %.2f GB", monitor.totalMemory))
                
                Divider()
                Button("종료") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        } label: {
            HStack {
                Image(systemName: "memorychip")
                // 메뉴바에 "16.4 GB (51%)" 형태로 표시되도록 수정
                Text(String(format: "%.1f GB (%.0f%%)", monitor.usedMemory, monitor.usedPercentage))
            }
        }
    }
}
class MemoryMonitor: ObservableObject {
    @Published var usedMemory: Double = 0.0
    @Published var totalMemory: Double = 0.0
    @Published var usedPercentage: Double = 0.0 // 퍼센트를 저장할 변수 추가
    
    private var timer: Timer?
    
    init() {
        self.totalMemory = Double(ProcessInfo.processInfo.physicalMemory) / (1024.0 * 1024.0 * 1024.0)
        
        updateMemoryUsage()
        
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.updateMemoryUsage()
        }
    }
    
    deinit {
        timer?.invalidate()
    }
    
    private func updateMemoryUsage() {
        var stats = vm_statistics64()
        var count = UInt32(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        
        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, reboundPtr, &count)
            }
        }
        
        if result == KERN_SUCCESS {
            let pageSize = Double(getpagesize())
            
            let active = Double(stats.active_count) * pageSize
            let inactive = Double(stats.inactive_count) * pageSize
            let wired = Double(stats.wire_count) * pageSize
            let compressed = Double(stats.compressor_page_count) * pageSize
            
            let totalUsedBytes = active + inactive + wired + compressed
            let totalUsedGB = totalUsedBytes / (1024.0 * 1024.0 * 1024.0)
            
            // 사용량 퍼센트 계산
            let percentage = (totalUsedGB / self.totalMemory) * 100.0
            
            DispatchQueue.main.async {
                self.usedMemory = totalUsedGB
                self.usedPercentage = percentage // 메인 스레드에서 UI 업데이트
            }
        }
    }
}
