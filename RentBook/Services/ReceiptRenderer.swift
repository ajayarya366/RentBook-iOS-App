import CoreGraphics
import Foundation
import UIKit

enum ReceiptRenderer {
    private static let emeraldDeep = UIColor(red: 0.0 / 255.0, green: 72.0 / 255.0, blue: 72.0 / 255.0, alpha: 1.0)
    private static let emeraldMid = UIColor(red: 0.0 / 255.0, green: 91.0 / 255.0, blue: 87.0 / 255.0, alpha: 1.0)
    private static let emeraldEnd = UIColor(red: 0.0 / 255.0, green: 104.0 / 255.0, blue: 90.0 / 255.0, alpha: 1.0)
    private static let canvasCream = UIColor(red: 249.0 / 255.0, green: 246.0 / 255.0, blue: 241.0 / 255.0, alpha: 1.0)
    private static let warmBorder = UIColor(red: 227.0 / 255.0, green: 221.0 / 255.0, blue: 211.0 / 255.0, alpha: 1.0)
    private static let mintFill = UIColor(red: 222.0 / 255.0, green: 240.0 / 255.0, blue: 236.0 / 255.0, alpha: 1.0)
    private static let inkPrimary = UIColor(red: 7.0 / 255.0, green: 31.0 / 255.0, blue: 32.0 / 255.0, alpha: 1.0)
    private static let inkMuted = UIColor(red: 86.0 / 255.0, green: 103.0 / 255.0, blue: 104.0 / 255.0, alpha: 1.0)
    private static let greenSuccess = UIColor(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0, alpha: 1.0)
    private static let redDestructive = UIColor(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0, alpha: 1.0)

    private static func formattedReceiptNumber(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Receipt" }
        if trimmed.hasPrefix("#") || trimmed.hasPrefix("RB-") { return trimmed }
        return "#\(trimmed)"
    }

    static func buildReceiptText(
        payment: RBPayment,
        bill: RBMonthlyBill,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBAppSettings?,
        previousDue: Double = 0
    ) -> String {
        let baseMonth = RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year)
        let monthLabel = bill.finalBillThrough.isEmpty
            ? baseMonth
            : "\(baseMonth) (Final · Till \(RBFormat.dateDisplay(bill.finalBillThrough)))"
        let recNo = formattedReceiptNumber(payment.receiptNo)

        var lines: [String] = [
            "*Payment Receipt \(recNo)*",
            "*\(building?.name ?? "RentBook")*",
        ]
        if let address = building?.address.trimmingCharacters(in: .whitespacesAndNewlines), !address.isEmpty {
            lines.append(address)
        }
        lines.append("*Room \(room?.roomNumber ?? "—")* · \(monthLabel)")
        lines.append("Tenant: \(tenant?.fullName ?? "Tenant")\(tenant?.contactNumber.isEmpty == false ? " (\(tenant?.contactNumber ?? ""))" : "")")
        lines.append("")
        lines.append("Rent: \(RBFormat.inr(bill.rentAmount))")

        if let fixed = bill.fixedElectricityAmount {
            lines.append("Fixed light bill: \(RBFormat.inr(fixed))")
        } else {
            lines.append("Meter: \(Int(bill.prevMeter.rounded())) → \(Int(bill.currMeter.rounded())) (\(Int(bill.unitsConsumed.rounded())) units × \(RBFormat.inr(bill.ratePerUnit))) = \(RBFormat.inr(bill.elecCharge))")
        }

        if bill.meterCharge > 0 {
            lines.append("Monthly meter fee: \(RBFormat.inr(bill.meterCharge))")
        }
        if bill.maintenanceCharge > 0 {
            lines.append("Maintenance: \(RBFormat.inr(bill.maintenanceCharge))")
        }
        if bill.discount > 0 {
            lines.append("Discount: -\(RBFormat.inr(bill.discount))")
        }
        if previousDue > 0 {
            lines.append("Previous unpaid dues: \(RBFormat.inr(previousDue))")
        }

        lines.append("*Month bill total: \(RBFormat.inr(bill.totalPayable))*")
        lines.append("*Paid now (\(payment.paymentMethod) on \(RBFormat.dateDisplay(payment.paymentDate))): \(RBFormat.inr(payment.amountReceived))*")
        if !payment.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("Note: \(payment.notes)")
        }
        lines.append("Total paid for month: \(RBFormat.inr(bill.amountPaid))")
        lines.append("Balance left on month: \(RBFormat.inr(bill.balanceDue))")
        if previousDue > 0 {
            lines.append("Total balance with previous dues: \(RBFormat.inr(RBBilling.round2(bill.balanceDue + previousDue)))")
        }
        if !payment.recordedBy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("Recorded by: \(payment.recordedBy)")
        }
        if let landlord = settings?.landlordName.trimmingCharacters(in: .whitespacesAndNewlines), !landlord.isEmpty {
            lines.append("Collected for: \(landlord)")
        }
        if let upi = settings?.upiId.trimmingCharacters(in: .whitespacesAndNewlines), !upi.isEmpty {
            lines.append("UPI: \(upi)")
        }
        return lines.joined(separator: "\n")
    }

    static func renderPDFData(
        payment: RBPayment,
        bill: RBMonthlyBill,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBAppSettings?,
        previousDue: Double = 0
    ) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        return renderer.pdfData { ctx in
            ctx.beginPage()
            drawReceipt(
                in: ctx.cgContext,
                rect: pageRect,
                payment: payment,
                bill: bill,
                building: building,
                room: room,
                tenant: tenant,
                settings: settings,
                previousDue: previousDue
            )
        }
    }

    static func renderPNGData(
        payment: RBPayment,
        bill: RBMonthlyBill,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBAppSettings?,
        previousDue: Double = 0
    ) -> Data? {
        let rect = CGRect(x: 0, y: 0, width: 595, height: 842)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        let renderer = UIGraphicsImageRenderer(size: rect.size, format: format)
        let image = renderer.image { ctx in
            drawReceipt(
                in: ctx.cgContext,
                rect: rect,
                payment: payment,
                bill: bill,
                building: building,
                room: room,
                tenant: tenant,
                settings: settings,
                previousDue: previousDue
            )
        }
        return image.pngData()
    }

    private static func drawReceipt(
        in cg: CGContext,
        rect: CGRect,
        payment: RBPayment,
        bill: RBMonthlyBill,
        building: RBBuilding?,
        room: RBRoom?,
        tenant: RBTenant?,
        settings: RBAppSettings?,
        previousDue: Double
    ) {
        UIColor.white.setFill()
        cg.fill(rect)

        let cardRect = rect.insetBy(dx: 28, dy: 28)
        let cardPath = UIBezierPath(roundedRect: cardRect, cornerRadius: 20)
        UIColor.white.setFill()
        cardPath.fill()
        warmBorder.setStroke()
        cardPath.lineWidth = 1.5
        cardPath.stroke()

        // Top Emerald Gradient Header
        let headerRect = CGRect(x: cardRect.minX, y: cardRect.minY, width: cardRect.width, height: 122)
        let headerMask = UIBezierPath(
            roundedRect: headerRect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: 20, height: 20)
        )
        cg.saveGState()
        headerMask.addClip()
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        if let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: [emeraldDeep.cgColor, emeraldEnd.cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            cg.drawLinearGradient(
                gradient,
                start: CGPoint(x: headerRect.minX, y: headerRect.minY),
                end: CGPoint(x: headerRect.maxX, y: headerRect.maxY),
                options: []
            )
        }
        cg.restoreGState()

        let padX = cardRect.minX + 26
        let baseMonthTitle = RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year)
        let monthTitle = bill.finalBillThrough.isEmpty
            ? baseMonthTitle
            : "\(baseMonthTitle) · Till \(RBFormat.dateDisplay(bill.finalBillThrough))"
        let recLabel = "Receipt \(formattedReceiptNumber(payment.receiptNo))"

        drawText(
            "PAYMENT RECEIPT",
            in: CGRect(x: padX, y: headerRect.minY + 20, width: 240, height: 16),
            font: .systemFont(ofSize: 10.5, weight: .bold),
            color: UIColor.white.withAlphaComponent(0.78)
        )
        let ownerTitle = (settings?.landlordName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? (settings?.landlordName ?? "")
            : (building?.name ?? "RentBook")
        drawText(
            ownerTitle,
            in: CGRect(x: padX, y: headerRect.minY + 39, width: 300, height: 28),
            font: .systemFont(ofSize: 21, weight: .bold),
            color: .white
        )
        let subPropertyLine = [building?.name, building?.address]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
        drawText(
            subPropertyLine.isEmpty ? "Rent & Electricity Receipt" : subPropertyLine,
            in: CGRect(x: padX, y: headerRect.minY + 70, width: 320, height: 22),
            font: .systemFont(ofSize: 11.5, weight: .medium),
            color: UIColor.white.withAlphaComponent(0.86)
        )

        drawText(
            recLabel,
            in: CGRect(x: headerRect.maxX - 210, y: headerRect.minY + 24, width: 184, height: 24),
            font: .systemFont(ofSize: 16, weight: .bold),
            color: .white,
            alignment: .right
        )
        drawText(
            "Paid \(RBFormat.dateDisplay(payment.paymentDate))",
            in: CGRect(x: headerRect.maxX - 210, y: headerRect.minY + 50, width: 184, height: 18),
            font: .systemFont(ofSize: 12, weight: .medium),
            color: UIColor.white.withAlphaComponent(0.88),
            alignment: .right
        )
        drawText(
            payment.paymentMethod,
            in: CGRect(x: headerRect.maxX - 210, y: headerRect.minY + 70, width: 184, height: 18),
            font: .systemFont(ofSize: 11.5, weight: .semibold),
            color: UIColor(red: 247.0 / 255.0, green: 172.0 / 255.0, blue: 77.0 / 255.0, alpha: 1.0),
            alignment: .right
        )

        // Warm Info Card
        var y = headerRect.maxY + 22
        let infoRect = CGRect(x: padX, y: y, width: cardRect.width - 52, height: 86)
        let infoPath = UIBezierPath(roundedRect: infoRect, cornerRadius: 12)
        canvasCream.setFill()
        infoPath.fill()
        warmBorder.setStroke()
        infoPath.lineWidth = 1
        infoPath.stroke()

        drawText(
            "TENANT",
            in: CGRect(x: infoRect.minX + 16, y: infoRect.minY + 12, width: 220, height: 14),
            font: .systemFont(ofSize: 9.5, weight: .bold),
            color: inkMuted
        )
        drawText(
            tenant?.fullName ?? "Tenant",
            in: CGRect(x: infoRect.minX + 16, y: infoRect.minY + 28, width: 240, height: 22),
            font: .systemFont(ofSize: 15.5, weight: .bold),
            color: inkPrimary
        )
        let tenantSub = [tenant?.contactNumber, tenant?.job]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
        drawText(
            tenantSub.isEmpty ? "Tenant record" : tenantSub,
            in: CGRect(x: infoRect.minX + 16, y: infoRect.minY + 53, width: 240, height: 18),
            font: .systemFont(ofSize: 11.5, weight: .regular),
            color: inkMuted
        )

        drawText(
            "ROOM & BILL PERIOD",
            in: CGRect(x: infoRect.maxX - 246, y: infoRect.minY + 12, width: 230, height: 14),
            font: .systemFont(ofSize: 9.5, weight: .bold),
            color: inkMuted,
            alignment: .right
        )
        drawText(
            "Room \(room?.roomNumber ?? "—") · \(monthTitle)",
            in: CGRect(x: infoRect.maxX - 246, y: infoRect.minY + 28, width: 230, height: 22),
            font: .systemFont(ofSize: 14.5, weight: .bold),
            color: inkPrimary,
            alignment: .right
        )
        drawText(
            building?.name ?? "Property",
            in: CGRect(x: infoRect.maxX - 246, y: infoRect.minY + 53, width: 230, height: 18),
            font: .systemFont(ofSize: 11.5, weight: .regular),
            color: inkMuted,
            alignment: .right
        )

        // Line Items Breakdown
        y = infoRect.maxY + 28
        drawText(
            "BILL BREAKDOWN",
            in: CGRect(x: padX, y: y, width: 220, height: 16),
            font: .systemFont(ofSize: 10.5, weight: .bold),
            color: emeraldMid
        )
        y += 22

        func drawLineRow(_ label: String, _ value: String, valueColor: UIColor = inkPrimary, bold: Bool = false) {
            drawText(
                label,
                in: CGRect(x: padX, y: y, width: cardRect.width - 180, height: 20),
                font: .systemFont(ofSize: bold ? 13.5 : 12.5, weight: bold ? .bold : .medium),
                color: bold ? inkPrimary : inkMuted
            )
            drawText(
                value,
                in: CGRect(x: cardRect.maxX - 200, y: y, width: 174, height: 20),
                font: .systemFont(ofSize: bold ? 13.5 : 12.5, weight: bold ? .bold : .semibold),
                color: valueColor,
                alignment: .right
            )
            y += 24
            cg.setStrokeColor(warmBorder.cgColor)
            cg.setLineWidth(0.75)
            cg.move(to: CGPoint(x: padX, y: y - 4))
            cg.addLine(to: CGPoint(x: cardRect.maxX - 26, y: y - 4))
            cg.strokePath()
        }

        drawLineRow("Room rent", RBFormat.inr(bill.rentAmount))

        if let fixed = bill.fixedElectricityAmount {
            drawLineRow("Fixed light bill", RBFormat.inr(fixed))
        } else {
            let meterDesc = "Electricity (\(Int(bill.prevMeter.rounded())) → \(Int(bill.currMeter.rounded())) · \(Int(bill.unitsConsumed.rounded())) units × \(RBFormat.inr(bill.ratePerUnit)))"
            drawLineRow(meterDesc, RBFormat.inr(bill.elecCharge))
        }

        if bill.meterCharge > 0 {
            drawLineRow("Monthly meter fee", RBFormat.inr(bill.meterCharge))
        }
        if bill.maintenanceCharge > 0 {
            drawLineRow("Maintenance", RBFormat.inr(bill.maintenanceCharge))
        }
        if bill.discount > 0 {
            drawLineRow("Discount", "-\(RBFormat.inr(bill.discount))", valueColor: greenSuccess)
        }
        if abs(previousDue) > 0.005 {
            drawLineRow(
                previousDue < 0 ? "Previous credit" : "Previous unpaid dues",
                RBFormat.inr(previousDue),
                valueColor: previousDue < 0 ? greenSuccess : redDestructive
            )
        }

        y += 4
        drawLineRow("Total month bill", RBFormat.inr(bill.totalPayable), valueColor: inkPrimary, bold: true)

        // Highlighted Payment Box
        y += 14
        let paidBoxHeight: CGFloat = previousDue > 0 ? 112 : 90
        let paidRect = CGRect(x: padX, y: y, width: cardRect.width - 52, height: paidBoxHeight)
        let paidPath = UIBezierPath(roundedRect: paidRect, cornerRadius: 14)
        mintFill.setFill()
        paidPath.fill()
        emeraldMid.withAlphaComponent(0.25).setStroke()
        paidPath.lineWidth = 1
        paidPath.stroke()

        drawText(
            "AMOUNT PAID NOW (\(payment.paymentMethod.uppercased()))",
            in: CGRect(x: paidRect.minX + 18, y: paidRect.minY + 16, width: 300, height: 16),
            font: .systemFont(ofSize: 10.5, weight: .bold),
            color: emeraldMid
        )
        drawText(
            RBFormat.inr(payment.amountReceived),
            in: CGRect(x: paidRect.maxX - 200, y: paidRect.minY + 12, width: 182, height: 30),
            font: .systemFont(ofSize: 22, weight: .heavy),
            color: emeraldDeep,
            alignment: .right
        )

        drawText(
            "Total paid for month: \(RBFormat.inr(bill.amountPaid))",
            in: CGRect(x: paidRect.minX + 18, y: paidRect.minY + 52, width: 250, height: 18),
            font: .systemFont(ofSize: 12, weight: .medium),
            color: inkPrimary
        )
        drawText(
            "Month balance left: \(RBFormat.inr(bill.balanceDue))",
            in: CGRect(x: paidRect.maxX - 230, y: paidRect.minY + 52, width: 212, height: 18),
            font: .systemFont(ofSize: 12, weight: .bold),
            color: bill.balanceDue > 0 ? redDestructive : greenSuccess,
            alignment: .right
        )

        if previousDue > 0 {
            let totalBal = RBBilling.round2(bill.balanceDue + previousDue)
            drawText(
                "Total balance with previous dues: \(RBFormat.inr(totalBal))",
                in: CGRect(x: paidRect.minX + 18, y: paidRect.minY + 76, width: paidRect.width - 36, height: 18),
                font: .systemFont(ofSize: 12, weight: .bold),
                color: totalBal > 0 ? redDestructive : greenSuccess,
                alignment: .right
            )
        }

        // Notes & Footer
        y = paidRect.maxY + 24
        if !payment.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            drawText(
                "Notes: \(payment.notes)",
                in: CGRect(x: padX, y: y, width: cardRect.width - 52, height: 36),
                font: .systemFont(ofSize: 11.5, weight: .regular),
                color: inkMuted
            )
            y += 32
        }

        if !payment.recordedBy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            drawText(
                "Recorded by: \(payment.recordedBy)",
                in: CGRect(x: padX, y: y, width: cardRect.width - 52, height: 18),
                font: .systemFont(ofSize: 11, weight: .medium),
                color: inkMuted
            )
        }

        let footerParts = [
            settings?.landlordName.trimmingCharacters(in: .whitespacesAndNewlines),
            settings?.landlordPhone.trimmingCharacters(in: .whitespacesAndNewlines),
            settings?.upiId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? "UPI: \(settings?.upiId ?? "")" : nil
        ].compactMap { $0 }.filter { !$0.isEmpty }

        if !footerParts.isEmpty {
            drawText(
                footerParts.joined(separator: "  ·  "),
                in: CGRect(x: padX, y: cardRect.maxY - 54, width: cardRect.width - 52, height: 16),
                font: .systemFont(ofSize: 10.5, weight: .medium),
                color: inkMuted,
                alignment: .center
            )
        }
        drawText(
            "Thank you — RentBook Room Manager",
            in: CGRect(x: padX, y: cardRect.maxY - 34, width: cardRect.width - 52, height: 16),
            font: .systemFont(ofSize: 10.5, weight: .semibold),
            color: emeraldMid,
            alignment: .center
        )
    }

    private static func drawText(
        _ string: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
        (string as NSString).draw(in: rect, withAttributes: attrs)
    }
}
