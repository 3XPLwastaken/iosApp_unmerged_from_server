//
//  EventExtension.swift
//  iosApp
//
//  Created by Brennan Reinhard on 7/3/25.
//

import Foundation
import Shared


// probably should just move to event data class but i dont feel like writing kotlin rn
extension Event {
    var startDate: Date! {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        return isoFormatter.date(from: self.startTime)
    }
    
    var endDate: Date! {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        return isoFormatter.date(from: self.endTime)
    }
    
    var isOver: Bool {
        if Date.now > endDate {
            return true
        }
        
        return false
    }
    
    func hoursUntilEvent() -> Double? {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let eventDate = isoFormatter.date(from: self.startTime) else { return nil }
        
        let now = Date()
        let timeInterval = eventDate.timeIntervalSince(now)
        
        return timeInterval / 3600
    }
    
    var timeUntilEvent: String {
        guard let hours = hoursUntilEvent() else { return "Unknown" }
        
        if isOver {
            return "ENDED"
        } else if hours < 0 {
            return "LIVE"
        } else if hours < 1 {
            let minutes = Int(hours * 60)
            return "\(minutes)m"
        } else if hours < 24 {
            let wholeHours = Int(hours)
            let minutes = Int((hours - Double(wholeHours)) * 60)
            if minutes == 0 {
                return "\(wholeHours)h"
            } else {
                return "\(wholeHours)h \(minutes)m"
            }
        } else {
            let days = Int(hours / 24)
            let remainingHours = Int(hours.truncatingRemainder(dividingBy: 24))
            if remainingHours == 0 {
                return "\(days)d"
            } else {
                return "\(days)d \(remainingHours)h"
            }
        }
    }
    
    var isLive: Bool {
         let isoFormatter = ISO8601DateFormatter()
         isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
         
         guard let startDate = isoFormatter.date(from: self.startTime),
               let endDate = isoFormatter.date(from: self.endTime) else {
             return false
         }
         
         let now = Date()
         return now >= startDate && now <= endDate && !isOver
     }
}

// i love kmp 🤩
extension Event: @retroactive Identifiable { }
