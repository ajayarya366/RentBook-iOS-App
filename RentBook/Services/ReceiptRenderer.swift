import Foundation
import UIKit

enum ReceiptRenderer {
    static func buildReceiptText(
        payment: RBPayment,
        bill: RBMonthlyBill?,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBSettingsDTO
    ) -> String {
        let monthLabel = bill.map { RBFormat.monthTitle(monthZeroBased: $0.month, year: $0.year) } ?? "—"
        let remDue = bill?.balanceDue ?? payment.balanceAfterPayment
        let landlord = settings.landlordName.isEmpty ? (building?.name ?? "RentBook") : settings.landlordName

        var lines: [String] = [
            "RENT PAYMENT RECEIPT",
            landlord,
            "Receipt No: \(payment.receiptNo)",
            "Date: \(RBFormat.dateDisplay(payment.paymentDate))",
            "------------------------------",
            "Building: \(building?.name ?? "Building")",
            "Room: \(room?.roomNumber ?? "—")\(room.map { " (\($0.type))" } ?? "")",
            "Tenant: \(tenant?.fullName ?? "Tenant")\(tenant?.contactNumber.isEmpty == false ? " (\(tenant!.contactNumber))" : "")",
            "Billing Month: \(monthLabel)",
            "------------------------------"
        ]
        if let b = bill {
            lines.append("Monthly Room Rent: \(RBFormat.inr(b.rentAmount))")
            lines.append("Electricity (\(Int(b.prevMeter)) -> \(Int(b.currMeter)) = \(b.unitsConsumed) u × ₹\(Int(b.ratePerUnit))): \(RBFormat.inr(b.elecCharge))")
            if b.maintenanceCharge > 0 {
                lines.append("Maintenance Charges: \(RBFormat.inr(b.maintenanceCharge))")
            }
            lines.append("Total Payable: \(RBFormat.inr(b.totalPayable))")
            lines.append("------------------------------")
        }
        lines.append("Amount Paid (This Receipt): \(RBFormat.inr(payment.amountReceived))")
        if let b = bill {
            lines.append("Total Paid So Far: \(RBFormat.inr(b.amountPaid))")
        }
        lines.append("Remaining Outstanding Due: \(RBFormat.inr(remDue))")
        lines.append("Payment Mode: \(payment.paymentMethod)")
        lines.append("Recorded By: \(payment.recordedBy)")
        if !payment.notes.isEmpty { lines.append("Note: \(payment.notes)") }
        if !settings.upiId.isEmpty { lines.append("UPI ID: \(settings.upiId)") }
        return lines.joined(separator: "\n")
    }

    static func renderPDFData(
        payment: RBPayment,
        bill: RBMonthlyBill?,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBSettingsDTO
    ) -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 595.28, height: 841.89) // A4
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        return renderer.pdfData { ctx in
            ctx.beginPage()
            drawReceipt(in: bounds, cgContext: ctx.cgContext, payment: payment, bill: bill, building: building, room: room, tenant: tenant, settings: settings)
        }
    }

    static func renderPNGData(
        payment: RBPayment,
        bill: RBMonthlyBill?,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBSettingsDTO
    ) -> Data? {
        let bounds = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        let renderer = UIGraphicsImageRenderer(bounds: bounds, format: format)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(bounds)
            drawReceipt(in: bounds, cgContext: ctx.cgContext, payment: payment, bill: bill, building: building, room: room, tenant: tenant, settings: settings)
        }
        return image.pngData()
    }

    private static func drawReceipt(
        in rect: CGRect,
        cgContext: CGContext,
        payment: RBPayment,
        bill: RBMonthlyBill?,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBSettingsDTO
    ) {
        let w = rect.width
        let h = rect.height
        let pad: CGFloat = 34

        // iOS Blue Gradient Header
        let headerRect = CGRect(x: 0, y: 0, width: w, height: 136)
        let colors = [
            UIColor(red: 0.0, green: 81.0 / 255.0, blue: 213.0 / 255.0, alpha: 1.0).cgColor,
            UIColor(red: 0.0, green: 122.0 / 255.0, blue: 1.0, alpha: 1.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            cgContext.saveGState()
            cgContext.clip(to: headerRect)
            cgContext.drawLinearGradient(grad, start: .zero, end: CGPoint(x: w, y: 136), options: [])
            cgContext.restoreGState()
        }

        let drawText: (String, CGPoint, CGFloat, UIFont.Weight, UIColor, NSTextAlignment, CGFloat) -> Void = { text, origin, size, weight, color, align, width in
            let p = NSMutableParagraphStyle()
            p.alignment = align
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: size, weight: weight),
                .foregroundColor: color,
                .paragraphStyle: p
            ]
            NSString(string: text).draw(in: CGRect(x: origin.x, y: origin.y, width: width, height: size * 1.5), withAttributes: attrs)
        }

        drawText("RENT PAYMENT RECEIPT", CGPoint(x: pad, y: 28), 11, .bold, UIColor.white.withAlphaComponent(0.85), .left, 260)
        drawText(building?.name ?? settings.landlordName, CGPoint(x: pad, y: 50), 22, .bold, .white, .left, 340)
        let sub = [building?.address ?? "", settings.landlordPhone].filter { !$0.isEmpty }.joined(separator: " • ")
        if !sub.isEmpty {
            drawText(sub, CGPoint(x: pad, y: 86), 12, .medium, UIColor.white.withAlphaComponent(0.9), .left, 360)
        }

        drawText(payment.receiptNo, CGPoint(x: w - pad - 180, y: 32), 16, .bold, .white, .right, 180)
        drawText(RBFormat.dateDisplay(payment.paymentDate), CGPoint(x: w - pad - 180, y: 58), 12, .medium, UIColor.white.withAlphaComponent(0.9), .right, 180)

        // Info Card
        var y: CGFloat = 160
        let boxRect = CGRect(x: pad, y: y, width: w - pad * 2, height: 112)
        let boxPath = UIBezierPath(roundedRect: boxRect, cornerRadius: 14)
        UIColor(red: 242.0 / 255.0, green: 245.0 / 255.0, blue: 250.0 / 255.0, alpha: 1.0).setFill()
        boxPath.fill()
        UIColor(red: 226.0 / 255.0, green: 232.0 / 255.0, blue: 240.0 / 255.0, alpha: 1.0).setStroke()
        boxPath.lineWidth = 1
        boxPath.stroke()

        let labelColor = UIColor(red: 104.0 / 255.0, green: 112.0 / 255.0, blue: 125.0 / 255.0, alpha: 1.0)
        let inkColor = UIColor(red: 28.0 / 255.0, green: 28.0 / 255.0, blue: 30.0 / 255.0, alpha: 1.0)
        let halfW = (w - pad * 2) / 2 - 20

        drawText("TENANT NAME", CGPoint(x: pad + 16, y: y + 14), 10, .bold, labelColor, .left, halfW)
        drawText(tenant?.fullName ?? "Tenant", CGPoint(x: pad + 16, y: y + 29), 14, .bold, inkColor, .left, halfW)
        drawText("PHONE", CGPoint(x: w / 2 + 10, y: y + 14), 10, .bold, labelColor, .left, halfW)
        drawText(tenant?.contactNumber.isEmpty == false ? tenant!.contactNumber : "—", CGPoint(x: w / 2 + 10, y: y + 29), 14, .bold, inkColor, .left, halfW)

        drawText("ROOM", CGPoint(x: pad + 16, y: y + 64), 10, .bold, labelColor, .left, halfW)
        drawText("Room \(room?.roomNumber ?? "—")\(room.map { " (\($0.type))" } ?? "")", CGPoint(x: pad + 16, y: y + 79), 14, .bold, inkColor, .left, halfW)
        drawText("BILLING MONTH", CGPoint(x: w / 2 + 10, y: y + 64), 10, .bold, labelColor, .left, halfW)
        drawText(bill.map { RBFormat.monthTitle(monthZeroBased: $0.month, year: $0.year) } ?? "—", CGPoint(x: w / 2 + 10, y: y + 79), 14, .bold, inkColor, .left, halfW)

        // Bill Breakdown
        y = 304
        drawText("BILL BREAKDOWN", CGPoint(x: pad, y: y), 11, .bold, labelColor, .left, 200)
        drawText("AMOUNT", CGPoint(x: w - pad - 150, y: y), 11, .bold, labelColor, .right, 150)
        y += 22
        cgContext.setStrokeColor(UIColor(red: 226.0 / 255.0, green: 232.0 / 255.0, blue: 240.0 / 255.0, alpha: 1.0).cgColor)
        cgContext.setLineWidth(1)
        cgContext.move(to: CGPoint(x: pad, y: y))
        cgContext.addLine(to: CGPoint(x: w - pad, y: y))
        cgContext.strokePath()

        if let b = bill {
            let drawRow: (String, String, String, Bool) -> Void = { title, amt, sub, isBold in
                y += 16
                drawText(title, CGPoint(x: pad, y: y), 14, isBold ? .bold : .medium, inkColor, .left, 340)
                drawText(amt, CGPoint(x: w - pad - 160, y: y), 14, .bold, inkColor, .right, 160)
                if !sub.isEmpty {
                    y += 19
                    drawText(sub, CGPoint(x: pad, y: y), 11, .regular, labelColor, .left, w - pad * 2)
                }
                y += 16
            }

            drawRow("Monthly Room Rent", RBFormat.inr(b.rentAmount), "", false)
            drawRow(
                "Electricity Charges",
                RBFormat.inr(b.elecCharge),
                "Meter: \(Int(b.prevMeter)) → \(Int(b.currMeter)) (\(b.unitsConsumed) units × ₹\(Int(b.ratePerUnit))/unit)",
                false
            )
            drawRow("Maintenance Charges", RBFormat.inr(b.maintenanceCharge), "", false)

            y += 6
            cgContext.move(to: CGPoint(x: pad, y: y))
            cgContext.addLine(to: CGPoint(x: w - pad, y: y))
            cgContext.strokePath()
            drawRow("Total Bill Payable", RBFormat.inr(b.totalPayable), "", true)

            if b.amountPaid > payment.amountReceived {
                drawRow("Total Paid on Bill (All Receipts)", RBFormat.inr(b.amountPaid), "", false)
            }
        }

        // Paid Box
        y += 22
        let paidRect = CGRect(x: pad, y: y, width: w - pad * 2, height: 74)
        let paidPath = UIBezierPath(roundedRect: paidRect, cornerRadius: 14)
        UIColor(red: 230.0 / 255.0, green: 246.0 / 255.0, blue: 236.0 / 255.0, alpha: 1.0).setFill()
        paidPath.fill()

        let greenInk = UIColor(red: 19.0 / 255.0, green: 121.0 / 255.0, blue: 71.0 / 255.0, alpha: 1.0)
        drawText("AMOUNT PAID (THIS RECEIPT)", CGPoint(x: pad + 18, y: y + 16), 12, .bold, greenInk, .left, 280)
        drawText("\(payment.paymentMethod) • By \(payment.recordedBy)", CGPoint(x: pad + 18, y: y + 38), 11, .medium, greenInk.withAlphaComponent(0.88), .left, 280)
        drawText(RBFormat.inr(payment.amountReceived), CGPoint(x: w - pad - 200, y: y + 20), 24, .bold, greenInk, .right, 182)

        // Remaining Due Box
        let remDue = bill?.balanceDue ?? payment.balanceAfterPayment
        y += 90
        let dueRect = CGRect(x: pad, y: y, width: w - pad * 2, height: 54)
        let duePath = UIBezierPath(roundedRect: dueRect, cornerRadius: 12)
        let dueBg = remDue > 0
            ? UIColor(red: 254.0 / 255.0, green: 236.0 / 255.0, blue: 235.0 / 255.0, alpha: 1.0)
            : UIColor(red: 242.0 / 255.0, green: 245.0 / 255.0, blue: 250.0 / 255.0, alpha: 1.0)
        let dueText = remDue > 0
            ? UIColor(red: 217.0 / 255.0, green: 45.0 / 255.0, blue: 32.0 / 255.0, alpha: 1.0)
            : greenInk
        dueBg.setFill()
        duePath.fill()

        drawText("REMAINING OUTSTANDING DUE", CGPoint(x: pad + 18, y: y + 18), 13, .bold, dueText, .left, 260)
        drawText(RBFormat.inr(remDue), CGPoint(x: w - pad - 180, y: y + 16), 18, .bold, dueText, .right, 162)

        if !payment.notes.isEmpty {
            y += 72
            drawText("Note: \(payment.notes)", CGPoint(x: pad, y: y), 12, .regular, labelColor, .left, w - pad * 2)
        }

        let footer = [settings.landlordName, settings.upiId.isEmpty ? "" : "UPI: \(settings.upiId)", "Thank you for your payment"]
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
        drawText(footer, CGPoint(x: pad, y: h - 46), 11, .medium, labelColor, .center, w - pad * 2)
    }
}
