import Foundation
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct StatementExportView: View {
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @Query(sort: \FinanceTransaction.date, order: .reverse) private var transactions: [FinanceTransaction]

    @State private var period: StatementPeriod = .month
    @State private var selectedDate = Date.now
    @State private var includeDetailedTransactions = false
    @State private var statementDocument: StatementPDFDocument?
    @State private var isExporting = false
    @State private var isGenerating = false
    @State private var statusMessage: String?
    @State private var showStatus = false

    private let calendar = Calendar.current

    private var selectedTransactions: [FinanceTransaction] {
        let range = selectedRange
        return transactions.filter { transaction in
            transaction.date >= range.start && transaction.date <= range.end
        }
    }

    private var selectedRange: DateInterval {
        switch period {
        case .month:
            let start = calendar.startOfMonth(for: selectedDate)
            return DateInterval(start: start, end: min(calendar.endOfMonth(for: selectedDate), .now))

        case .year:
            let start = startOfYear(for: selectedDate)
            return DateInterval(start: start, end: min(endOfYear(for: selectedDate), .now))

        case .all:
            let earliestDate = transactions.map(\.date).min() ?? .now
            return DateInterval(start: min(earliestDate, .now), end: .now)
        }
    }

    private var totalIncome: Decimal {
        selectedTransactions
            .filter { $0.type == .income }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var totalExpenses: Decimal {
        selectedTransactions
            .filter { $0.type == .expense }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var difference: Decimal {
        totalIncome - totalExpenses
    }

    private var incomeCategories: [StatementCategorySummary] {
        categorySummaries(for: .income)
    }

    private var expenseCategories: [StatementCategorySummary] {
        categorySummaries(for: .expense)
    }

    var body: some View {
        List {
            Section {
                Picker("Obdobje", selection: $period) {
                    ForEach(StatementPeriod.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                periodNavigation
            } header: {
                Text("Obdobje")
            } footer: {
                Text("Izberi mesec, leto ali celotno obdobje od prve transakcije do danes.")
            }

            Section("Povzetek") {
                LabeledContent("Prihodki") {
                    Text(MoneyFormatter.string(totalIncome, currencyCode: baseCurrency))
                        .foregroundStyle(.green)
                }

                LabeledContent("Odhodki") {
                    Text(MoneyFormatter.string(totalExpenses, currencyCode: baseCurrency))
                        .foregroundStyle(.red)
                }

                LabeledContent("Razlika") {
                    Text(MoneyFormatter.signedString(difference, currencyCode: baseCurrency))
                        .fontWeight(.semibold)
                }

                LabeledContent("Transakcije", value: "\(selectedTransactions.count)")
            }

            Section("Prihodki po kategorijah") {
                categoryRows(incomeCategories, emptyText: "V izbranem obdobju ni prihodkov.")
            }

            Section("Odhodki po kategorijah") {
                categoryRows(expenseCategories, emptyText: "V izbranem obdobju ni odhodkov.")
            }

            Section {
                Toggle("Vključi podrobne transakcije", isOn: $includeDetailedTransactions)
            } header: {
                Text("Vsebina PDF")
            } footer: {
                Text(
                    includeDetailedTransactions
                        ? "PDF bo vseboval povzetek po kategorijah in še kompakten seznam vseh transakcij."
                        : "Priporočeno. PDF bo vseboval samo pregleden finančni povzetek po kategorijah, zato ostane kratek tudi pri veliko transakcijah."
                )
            }

            Section {
                Button {
                    createStatement()
                } label: {
                    HStack {
                        Label("Shrani PDF izpisek", systemImage: "doc.richtext")
                        Spacer()
                        if isGenerating {
                            ProgressView()
                        }
                    }
                }
                .disabled(selectedTransactions.isEmpty || isGenerating)
            } footer: {
                Text(
                    selectedTransactions.isEmpty
                        ? "Za izbrano obdobje ni transakcij."
                        : "Izpisek združi prihodke in odhodke po kategorijah. Prenosi so upoštevani samo v številu transakcij in ne vplivajo na prihodke, odhodke ali razliko."
                )
            }
        }
        .navigationTitle("Izpiski")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: $isExporting,
            document: statementDocument,
            contentType: .pdf,
            defaultFilename: statementFilename
        ) { result in
            statementDocument = nil
            switch result {
            case .success:
                statusMessage = "PDF izpisek je bil uspešno shranjen."
            case .failure(let error):
                statusMessage = "Izpiska ni bilo mogoče shraniti: \(error.localizedDescription)"
            }
            showStatus = true
        }
        .alert("My Finance", isPresented: $showStatus) {
            Button("V redu", role: .cancel) { }
        } message: {
            Text(statusMessage ?? "")
        }
    }

    private var periodNavigation: some View {
        HStack(spacing: 8) {
            if period == .all {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundStyle(.secondary)

                Text("Celotno obdobje")
                    .font(.subheadline.weight(.semibold))

                Spacer()
            } else {
                Button {
                    movePeriod(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(!canMoveBackward)
                .opacity(canMoveBackward ? 1 : 0.28)
                .accessibilityLabel("Prejšnje obdobje")

                Spacer()

                Text(periodTitle)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer()

                Button {
                    movePeriod(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(!canMoveForward)
                .opacity(canMoveForward ? 1 : 0.28)
                .accessibilityLabel("Naslednje obdobje")
            }
        }
    }

    @ViewBuilder
    private func categoryRows(_ items: [StatementCategorySummary], emptyText: String) -> some View {
        if items.isEmpty {
            Text(emptyText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            ForEach(items) { item in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .lineLimit(1)

                        Text("\(item.transactionCount) trans.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 12)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(MoneyFormatter.string(item.amount, currencyCode: baseCurrency))
                            .fontWeight(.semibold)

                        Text(percentageString(item.percentage))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var periodTitle: String {
        switch period {
        case .month:
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "sl_SI")
            formatter.dateFormat = "LLLL yyyy"
            return formatter.string(from: selectedDate).capitalized

        case .year:
            return String(calendar.component(.year, from: selectedDate))

        case .all:
            return "Celotno obdobje"
        }
    }

    private var canMoveForward: Bool {
        switch period {
        case .month:
            return calendar.startOfMonth(for: selectedDate) < calendar.startOfMonth(for: .now)
        case .year:
            return startOfYear(for: selectedDate) < startOfYear(for: .now)
        case .all:
            return false
        }
    }

    private var canMoveBackward: Bool {
        guard let earliestDate = transactions.map(\.date).min() else { return false }

        switch period {
        case .month:
            return calendar.startOfMonth(for: selectedDate) > calendar.startOfMonth(for: earliestDate)
        case .year:
            return startOfYear(for: selectedDate) > startOfYear(for: earliestDate)
        case .all:
            return false
        }
    }

    private var statementFilename: String {
        let suffix: String
        switch period {
        case .month:
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM"
            suffix = formatter.string(from: selectedDate)
        case .year:
            suffix = String(calendar.component(.year, from: selectedDate))
        case .all:
            suffix = "Vse"
        }
        return "MyFinance-Izpisek-\(suffix).pdf"
    }

    private func categorySummaries(for type: TransactionType) -> [StatementCategorySummary] {
        let matchingTransactions = selectedTransactions.filter { $0.type == type }
        let total = matchingTransactions.reduce(Decimal.zero) { $0 + $1.amount }
        var grouped: [String: (amount: Decimal, count: Int)] = [:]

        for transaction in matchingTransactions {
            let name = transaction.category?.name ?? "Brez kategorije"
            let current = grouped[name] ?? (Decimal.zero, 0)
            grouped[name] = (current.amount + transaction.amount, current.count + 1)
        }

        return grouped.map { name, value in
            let percentage: Double
            if total > 0 {
                percentage = NSDecimalNumber(decimal: (value.amount / total) * 100).doubleValue
            } else {
                percentage = 0
            }

            return StatementCategorySummary(
                type: type,
                name: name,
                amount: value.amount,
                transactionCount: value.count,
                percentage: percentage
            )
        }
        .sorted {
            if $0.amount == $1.amount {
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            return $0.amount > $1.amount
        }
    }

    private func percentageString(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        let number = formatter.string(from: NSNumber(value: value)) ?? "0,0"
        return "\(number) %"
    }

    private func movePeriod(by value: Int) {
        let component: Calendar.Component
        switch period {
        case .month:
            component = .month
        case .year:
            component = .year
        case .all:
            return
        }

        guard let date = calendar.date(byAdding: component, value: value, to: selectedDate) else { return }
        selectedDate = min(date, .now)
    }

    private func startOfYear(for date: Date) -> Date {
        let components = calendar.dateComponents([.year], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    private func endOfYear(for date: Date) -> Date {
        let start = startOfYear(for: date)
        return calendar.date(byAdding: DateComponents(year: 1, second: -1), to: start) ?? date
    }

    private func createStatement() {
        guard !selectedTransactions.isEmpty else { return }

        let report = StatementReport(
            periodTitle: periodTitle,
            range: selectedRange,
            generatedAt: .now,
            currencyCode: baseCurrency,
            income: totalIncome,
            expenses: totalExpenses,
            incomeCategories: incomeCategories,
            expenseCategories: expenseCategories,
            includeDetailedTransactions: includeDetailedTransactions,
            transactions: selectedTransactions.map { transaction in
                StatementTransaction(
                    date: transaction.date,
                    type: transaction.type,
                    amount: transaction.amount,
                    categoryName: transaction.category?.name,
                    accountName: transaction.account?.name,
                    transferAccountName: transaction.transferAccount?.name,
                    note: transaction.note
                )
            }
        )

        isGenerating = true
        Task { @MainActor in
            await Task.yield()
            let data = StatementPDFGenerator.makePDF(report: report)
            statementDocument = StatementPDFDocument(data: data)
            isGenerating = false
            isExporting = true
        }
    }
}

private enum StatementPeriod: String, CaseIterable, Identifiable {
    case month
    case year
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .month: "Mesec"
        case .year: "Leto"
        case .all: "Vse"
        }
    }
}

private struct StatementReport {
    let periodTitle: String
    let range: DateInterval
    let generatedAt: Date
    let currencyCode: String
    let income: Decimal
    let expenses: Decimal
    let incomeCategories: [StatementCategorySummary]
    let expenseCategories: [StatementCategorySummary]
    let includeDetailedTransactions: Bool
    let transactions: [StatementTransaction]

    var difference: Decimal { income - expenses }
    var transferCount: Int { transactions.filter { $0.type == .transfer }.count }
}

private struct StatementCategorySummary: Identifiable {
    let type: TransactionType
    let name: String
    let amount: Decimal
    let transactionCount: Int
    let percentage: Double

    var id: String { "\(type.rawValue)-\(name)" }
}

private struct StatementTransaction {
    let date: Date
    let type: TransactionType
    let amount: Decimal
    let categoryName: String?
    let accountName: String?
    let transferAccountName: String?
    let note: String
}

private struct StatementPDFDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.pdf] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private enum StatementPDFGenerator {
    private static let pageSize = CGSize(width: 595, height: 842)
    private static let margin: CGFloat = 40
    private static let contentWidth = pageSize.width - (margin * 2)
    private static let primaryText = UIColor(white: 0.08, alpha: 1)
    private static let secondaryText = UIColor(white: 0.36, alpha: 1)
    private static let tertiaryText = UIColor(white: 0.52, alpha: 1)
    private static let cardBackground = UIColor(white: 0.96, alpha: 1)
    private static let tableHeaderBackground = UIColor(white: 0.94, alpha: 1)
    private static let separatorColor = UIColor(white: 0.84, alpha: 1)

    static func makePDF(report: StatementReport) -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))
        let dateFormatter = makeDateFormatter(format: "dd. MM. yyyy")
        let dateTimeFormatter = makeDateFormatter(format: "dd. MM. yyyy 'ob' HH:mm")

        return renderer.pdfData { context in
            var y: CGFloat = 0
            var pageNumber = 0

            func beginPage() {
                context.beginPage()
                context.cgContext.setFillColor(UIColor.white.cgColor)
                context.cgContext.fill(CGRect(origin: .zero, size: pageSize))
                pageNumber += 1
                y = margin

                if pageNumber > 1 {
                    drawText(
                        "MyFinance - Finančni izpisek",
                        frame: CGRect(x: margin, y: y, width: contentWidth, height: 18),
                        font: .systemFont(ofSize: 10, weight: .semibold),
                        color: secondaryText
                    )
                    y += 28
                }
            }

            @discardableResult
            func ensureSpace(_ requiredHeight: CGFloat) -> Bool {
                if y + requiredHeight > pageSize.height - margin - 24 {
                    drawPageNumber(pageNumber)
                    beginPage()
                    return true
                }
                return false
            }

            func drawCategorySection(title: String, items: [StatementCategorySummary]) {
                ensureSpace(68)

                drawText(
                    title,
                    frame: CGRect(x: margin, y: y, width: contentWidth, height: 24),
                    font: .systemFont(ofSize: 17, weight: .bold),
                    color: primaryText
                )
                y += 30

                guard !items.isEmpty else {
                    drawText(
                        "Ni podatkov za izbrano obdobje.",
                        frame: CGRect(x: margin, y: y, width: contentWidth, height: 20),
                        font: .systemFont(ofSize: 10),
                        color: secondaryText
                    )
                    y += 32
                    return
                }

                drawCategoryTableHeader(originY: y)
                y += 22

                for item in items {
                    let didStartNewPage = ensureSpace(27)
                    if didStartNewPage {
                        drawText(
                            "\(title) - nadaljevanje",
                            frame: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                            font: .systemFont(ofSize: 14, weight: .bold),
                            color: primaryText
                        )
                        y += 28
                        drawCategoryTableHeader(originY: y)
                        y += 22
                    }

                    drawCategoryRow(item, currencyCode: report.currencyCode, originY: y)
                    y += 27
                }

                y += 14
            }

            func drawTransactionTableHeader() {
                let frame = CGRect(x: margin, y: y, width: contentWidth, height: 22)
                tableHeaderBackground.setFill()
                UIBezierPath(roundedRect: frame, cornerRadius: 5).fill()

                drawText(
                    "Datum",
                    frame: CGRect(x: margin + 8, y: y + 5, width: 70, height: 14),
                    font: .systemFont(ofSize: 8, weight: .semibold),
                    color: secondaryText
                )
                drawText(
                    "Opis",
                    frame: CGRect(x: margin + 80, y: y + 5, width: 205, height: 14),
                    font: .systemFont(ofSize: 8, weight: .semibold),
                    color: secondaryText
                )
                drawText(
                    "Račun",
                    frame: CGRect(x: margin + 287, y: y + 5, width: 115, height: 14),
                    font: .systemFont(ofSize: 8, weight: .semibold),
                    color: secondaryText
                )
                drawText(
                    "Znesek",
                    frame: CGRect(x: margin + 405, y: y + 5, width: 102, height: 14),
                    font: .systemFont(ofSize: 8, weight: .semibold),
                    color: secondaryText,
                    alignment: .right
                )
                y += 24
            }

            beginPage()

            drawText(
                "MyFinance",
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 26),
                font: .systemFont(ofSize: 22, weight: .bold),
                color: primaryText
            )
            y += 31

            drawText(
                "Finančni izpisek",
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 34),
                font: .systemFont(ofSize: 28, weight: .bold),
                color: primaryText
            )
            y += 39

            drawText(
                report.periodTitle,
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                font: .systemFont(ofSize: 15, weight: .semibold),
                color: secondaryText
            )
            y += 24

            let rangeText = "\(dateFormatter.string(from: report.range.start)) - \(dateFormatter.string(from: report.range.end))"
            drawText(
                rangeText,
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 18),
                font: .systemFont(ofSize: 10),
                color: secondaryText
            )
            y += 34

            drawSummary(report: report, originY: y)
            y += 82

            let countText: String
            if report.transferCount > 0 {
                countText = "\(report.transactions.count) transakcij · od tega \(report.transferCount) prenosov"
            } else {
                countText = "\(report.transactions.count) transakcij"
            }
            drawText(
                countText,
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 18),
                font: .systemFont(ofSize: 9),
                color: tertiaryText
            )
            y += 30

            drawCategorySection(title: "Prihodki po kategorijah", items: report.incomeCategories)
            drawCategorySection(title: "Odhodki po kategorijah", items: report.expenseCategories)

            if report.includeDetailedTransactions {
                drawPageNumber(pageNumber)
                beginPage()

                drawText(
                    "Podrobne transakcije (\(report.transactions.count))",
                    frame: CGRect(x: margin, y: y, width: contentWidth, height: 26),
                    font: .systemFont(ofSize: 18, weight: .bold),
                    color: primaryText
                )
                y += 34
                drawTransactionTableHeader()

                for transaction in report.transactions.sorted(by: { $0.date > $1.date }) {
                    let hasNote = !transaction.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    let rowHeight: CGFloat = hasNote ? 38 : 28
                    let didStartNewPage = ensureSpace(rowHeight + 2)
                    if didStartNewPage {
                        drawText(
                            "Podrobne transakcije - nadaljevanje",
                            frame: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                            font: .systemFont(ofSize: 14, weight: .bold),
                            color: primaryText
                        )
                        y += 28
                        drawTransactionTableHeader()
                    }

                    drawCompactTransactionRow(
                        transaction,
                        currencyCode: report.currencyCode,
                        dateFormatter: dateFormatter,
                        originY: y,
                        height: rowHeight
                    )
                    y += rowHeight
                }
            }

            ensureSpace(50)
            y += 10
            drawSeparator(y: y)
            y += 12
            drawText(
                "Ustvarjeno \(dateTimeFormatter.string(from: report.generatedAt)) | podatki so shranjeni lokalno v MyFinance.",
                frame: CGRect(x: margin, y: y, width: contentWidth, height: 28),
                font: .systemFont(ofSize: 9),
                color: tertiaryText
            )

            drawPageNumber(pageNumber)
        }
    }

    private static func drawSummary(report: StatementReport, originY: CGFloat) {
        let gap: CGFloat = 8
        let itemWidth = (contentWidth - (gap * 2)) / 3
        let items: [(String, Decimal, UIColor)] = [
            ("Prihodki", report.income, .systemGreen),
            ("Odhodki", report.expenses, .systemRed),
            ("Razlika", report.difference, primaryText)
        ]

        for (index, item) in items.enumerated() {
            let x = margin + (CGFloat(index) * (itemWidth + gap))
            let frame = CGRect(x: x, y: originY, width: itemWidth, height: 68)
            let path = UIBezierPath(roundedRect: frame, cornerRadius: 10)
            cardBackground.setFill()
            path.fill()

            drawText(
                item.0,
                frame: CGRect(x: x + 10, y: originY + 10, width: itemWidth - 20, height: 16),
                font: .systemFont(ofSize: 9, weight: .semibold),
                color: secondaryText
            )

            let value = item.0 == "Razlika"
                ? MoneyFormatter.signedString(item.1, currencyCode: report.currencyCode)
                : MoneyFormatter.string(item.1, currencyCode: report.currencyCode)
            drawText(
                value,
                frame: CGRect(x: x + 10, y: originY + 32, width: itemWidth - 20, height: 24),
                font: .systemFont(ofSize: 13, weight: .bold),
                color: item.2,
                alignment: .left,
                minimumScaleFactor: 0.7
            )
        }
    }

    private static func drawCategoryTableHeader(originY: CGFloat) {
        let frame = CGRect(x: margin, y: originY, width: contentWidth, height: 20)
        tableHeaderBackground.setFill()
        UIBezierPath(roundedRect: frame, cornerRadius: 5).fill()

        drawText(
            "Kategorija",
            frame: CGRect(x: margin + 8, y: originY + 4, width: 225, height: 14),
            font: .systemFont(ofSize: 8, weight: .semibold),
            color: secondaryText
        )
        drawText(
            "Št.",
            frame: CGRect(x: margin + 240, y: originY + 4, width: 55, height: 14),
            font: .systemFont(ofSize: 8, weight: .semibold),
            color: secondaryText,
            alignment: .right
        )
        drawText(
            "Delež",
            frame: CGRect(x: margin + 302, y: originY + 4, width: 70, height: 14),
            font: .systemFont(ofSize: 8, weight: .semibold),
            color: secondaryText,
            alignment: .right
        )
        drawText(
            "Znesek",
            frame: CGRect(x: margin + 380, y: originY + 4, width: 127, height: 14),
            font: .systemFont(ofSize: 8, weight: .semibold),
            color: secondaryText,
            alignment: .right
        )
    }

    private static func drawCategoryRow(
        _ item: StatementCategorySummary,
        currencyCode: String,
        originY: CGFloat
    ) {
        drawText(
            item.name,
            frame: CGRect(x: margin + 8, y: originY + 5, width: 225, height: 16),
            font: .systemFont(ofSize: 10, weight: .medium),
            color: primaryText
        )
        drawText(
            "\(item.transactionCount)",
            frame: CGRect(x: margin + 240, y: originY + 5, width: 55, height: 16),
            font: .systemFont(ofSize: 9),
            color: secondaryText,
            alignment: .right
        )
        drawText(
            percentageText(item.percentage),
            frame: CGRect(x: margin + 302, y: originY + 5, width: 70, height: 16),
            font: .systemFont(ofSize: 9),
            color: secondaryText,
            alignment: .right
        )
        drawText(
            MoneyFormatter.string(item.amount, currencyCode: currencyCode),
            frame: CGRect(x: margin + 380, y: originY + 5, width: 127, height: 16),
            font: .systemFont(ofSize: 10, weight: .semibold),
            color: item.type == .income ? .systemGreen : .systemRed,
            alignment: .right,
            minimumScaleFactor: 0.75
        )

        drawSeparator(y: originY + 26)
    }

    private static func drawCompactTransactionRow(
        _ transaction: StatementTransaction,
        currencyCode: String,
        dateFormatter: DateFormatter,
        originY: CGFloat,
        height: CGFloat
    ) {
        let top = originY + 5
        let hasNote = !transaction.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        drawText(
            dateFormatter.string(from: transaction.date),
            frame: CGRect(x: margin + 8, y: top, width: 68, height: 15),
            font: .systemFont(ofSize: 8),
            color: secondaryText
        )

        drawText(
            transactionTitle(transaction),
            frame: CGRect(x: margin + 80, y: top, width: 205, height: 15),
            font: .systemFont(ofSize: 9, weight: .semibold),
            color: primaryText
        )

        if hasNote {
            drawText(
                transaction.note.trimmingCharacters(in: .whitespacesAndNewlines),
                frame: CGRect(x: margin + 80, y: top + 15, width: 205, height: 13),
                font: .systemFont(ofSize: 7.5),
                color: tertiaryText,
                lineBreakMode: .byTruncatingTail
            )
        }

        drawText(
            accountText(transaction),
            frame: CGRect(x: margin + 287, y: top, width: 115, height: 15),
            font: .systemFont(ofSize: 8),
            color: secondaryText
        )

        drawText(
            amountText(transaction, currencyCode: currencyCode),
            frame: CGRect(x: margin + 405, y: top, width: 102, height: 15),
            font: .systemFont(ofSize: 9, weight: .bold),
            color: amountColor(transaction.type),
            alignment: .right,
            minimumScaleFactor: 0.72
        )

        drawSeparator(y: originY + height - 1)
    }

    private static func transactionTitle(_ transaction: StatementTransaction) -> String {
        switch transaction.type {
        case .expense:
            return transaction.categoryName ?? "Brez kategorije"
        case .income:
            return transaction.categoryName ?? "Brez kategorije"
        case .transfer:
            return "Prenos"
        }
    }

    private static func accountText(_ transaction: StatementTransaction) -> String {
        let source = transaction.accountName ?? "Neznan račun"
        if transaction.type == .transfer {
            let destination = transaction.transferAccountName ?? "Neznan račun"
            return "\(source) -> \(destination)"
        }
        return source
    }

    private static func amountText(_ transaction: StatementTransaction, currencyCode: String) -> String {
        switch transaction.type {
        case .income:
            return "+" + MoneyFormatter.string(transaction.amount, currencyCode: currencyCode)
        case .expense:
            return "-" + MoneyFormatter.string(transaction.amount, currencyCode: currencyCode)
        case .transfer:
            return MoneyFormatter.string(transaction.amount, currencyCode: currencyCode)
        }
    }

    private static func amountColor(_ type: TransactionType) -> UIColor {
        switch type {
        case .income:
            return .systemGreen
        case .expense:
            return .systemRed
        case .transfer:
            return secondaryText
        }
    }

    private static func percentageText(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        let number = formatter.string(from: NSNumber(value: value)) ?? "0,0"
        return "\(number) %"
    }

    private static func drawSeparator(y: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageSize.width - margin, y: y))
        separatorColor.setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }

    private static func drawPageNumber(_ pageNumber: Int) {
        drawText(
            "Stran \(pageNumber)",
            frame: CGRect(x: margin, y: pageSize.height - 28, width: contentWidth, height: 14),
            font: .systemFont(ofSize: 8),
            color: tertiaryText,
            alignment: .right
        )
    }

    private static func drawText(
        _ text: String,
        frame: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left,
        minimumScaleFactor: CGFloat = 1,
        lineBreakMode: NSLineBreakMode = .byTruncatingTail
    ) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = lineBreakMode

        let attributed = NSAttributedString(
            string: text,
            attributes: [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: style
            ]
        )

        attributed.draw(
            with: frame,
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            context: nil
        )
    }

    private static func makeDateFormatter(format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.dateFormat = format
        return formatter
    }
}
