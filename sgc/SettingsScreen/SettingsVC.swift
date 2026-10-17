//
//  SettingsVC.swift
//  sgc
//
//  Created by roey ben arieh on 08/08/2022.
//

import UIKit

/// what has to be redone after a setting changes
private enum Apply {
    case dexcom
    case bluetooth
    case nothing
}

private final class TextRow {
    let title: String
    let placeholder: String
    let isSecret: Bool
    let keyboard: UIKeyboardType
    let apply: Apply
    let value: () -> String
    let save: (String) -> String?

    init(title: String, placeholder: String, isSecret: Bool = false, keyboard: UIKeyboardType = .default,
         apply: Apply, value: @escaping () -> String, save: @escaping (String) -> String?) {
        self.title = title
        self.placeholder = placeholder
        self.isSecret = isSecret
        self.keyboard = keyboard
        self.apply = apply
        self.value = value
        self.save = save
    }
}

private final class ToggleRow {
    let title: String
    let apply: Apply
    let isOn: () -> Bool
    let write: (Bool) -> Void

    init(title: String, apply: Apply, isOn: @escaping () -> Bool, write: @escaping (Bool) -> Void) {
        self.title = title
        self.apply = apply
        self.isOn = isOn
        self.write = write
    }
}

private enum Row {
    case text(TextRow)
    case toggle(ToggleRow)
    case testLogin
    case resetBluetooth
}

private func uuidRow(_ title: String, placeholder: String, read: @escaping () -> String, write: @escaping (String) -> Void) -> Row {
    .text(TextRow(title: title, placeholder: placeholder, keyboard: .asciiCapable, apply: .bluetooth,
                  value: read,
                  save: { text in
                      let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
                      guard AppSettings.isValidUUID(value) else { return "Enter a 4 or 8 digit hex UUID like FFE0, or a full UUID." }
                      write(value)
                      return nil
                  }))
}

private func numberRow(_ title: String, range: ClosedRange<Int>, apply: Apply,
                       read: @escaping () -> Int, write: @escaping (Int) -> Void,
                       check: @escaping (Int) -> String? = { _ in nil }) -> Row {
    .text(TextRow(title: title, placeholder: "\(range.lowerBound) to \(range.upperBound)", keyboard: .numberPad, apply: apply,
                  value: { String(read()) },
                  save: { text in
                      guard let value = Int(text.trimmingCharacters(in: .whitespaces)), range.contains(value) else {
                          return "Enter a number from \(range.lowerBound) to \(range.upperBound)."
                      }
                      if let error = check(value) {
                          return error
                      }
                      write(value)
                      return nil
                  }))
}

/// Settings tab: the Dexcom Share login and the HM-10 Bluetooth settings. Each field is saved when you leave it.
final class SettingsVC: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var sections: [(title: String?, footer: String?, rows: [Row])] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.register(SettingsTextCell.self, forCellReuseIdentifier: SettingsTextCell.reuseID)
        tableView.register(SettingsToggleCell.self, forCellReuseIdentifier: SettingsToggleCell.reuseID)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "button")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
        sections = [dexcomSection(), targetSection(), injectionSection(), bluetoothSection()]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        tableView.reloadData()
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: Sections

    private func dexcomSection() -> (title: String?, footer: String?, rows: [Row]) {
        let settings = AppSettings.shared
        let username = TextRow(title: "Username", placeholder: "email or username", isSecret: true,
                               keyboard: .emailAddress, apply: .dexcom,
                               value: { settings.dexcomUsername },
                               save: { text in
                                   let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
                                   guard !value.isEmpty else { return "The username can't be empty." }
                                   settings.dexcomUsername = value
                                   return nil
                               })
        let password = TextRow(title: "Password", placeholder: "password", isSecret: true, apply: .dexcom,
                               value: { settings.dexcomPassword },
                               save: { text in
                                   guard !text.isEmpty else { return "The password can't be empty." }
                                   settings.dexcomPassword = text
                                   return nil
                               })
        let region = ToggleRow(title: "Outside the US", apply: .dexcom,
                               isOn: { settings.dexcomOutsideUSA },
                               write: { settings.dexcomOutsideUSA = $0 })
        return (title: "Dexcom Share",
                footer: "Your Dexcom Share login, the same one the Dexcom app uses. It is stored in the Keychain.",
                rows: [.text(username), .text(password), .toggle(region), .testLogin])
    }

    private func targetSection() -> (title: String?, footer: String?, rows: [Row]) {
        let settings = AppSettings.shared
        return (title: "Glucose target",
                footer: "The target range is shaded on the Home graph. Insulin is only suggested above the middle of the range.",
                rows: [
                    numberRow("Target low (mg/dL)", range: AppSettings.targetLowLimits, apply: .nothing,
                              read: { settings.targetLow }, write: { settings.targetLow = $0 },
                              check: { $0 < settings.targetHigh ? nil : "The low target must be below the high target." }),
                    numberRow("Target high (mg/dL)", range: AppSettings.targetHighLimits, apply: .nothing,
                              read: { settings.targetHigh }, write: { settings.targetHigh = $0 },
                              check: { ($0 > settings.targetLow) && ($0 < settings.highGlucoseFrom) ? nil : "The high target must be above the low target and below the high glucose level." }),
                ])
    }

    private func injectionSection() -> (title: String?, footer: String?, rows: [Row]) {
        let settings = AppSettings.shared
        return (title: "Injection",
                footer: "Drop per unit is how many mg/dL one unit of insulin lowers your glucose. From the high glucose level up, the drop when high is used instead.",
                rows: [
                    numberRow("Drop per unit (mg/dL)", range: AppSettings.dropPerUnitLimits, apply: .nothing,
                              read: { settings.dropPerUnit }, write: { settings.dropPerUnit = $0 }),
                    numberRow("High glucose from (mg/dL)", range: AppSettings.highGlucoseFromLimits, apply: .nothing,
                              read: { settings.highGlucoseFrom }, write: { settings.highGlucoseFrom = $0 },
                              check: { $0 > settings.targetHigh ? nil : "The high glucose level must be above the high target." }),
                    numberRow("Drop per unit when high (mg/dL)", range: AppSettings.highDropPerUnitLimits, apply: .nothing,
                              read: { settings.highDropPerUnit }, write: { settings.highDropPerUnit = $0 }),
                ])
    }

    private func bluetoothSection() -> (title: String?, footer: String?, rows: [Row]) {
        let settings = AppSettings.shared
        return (title: "Bluetooth (HM-10)",
                footer: "The UUIDs must match the module. The HM-10 defaults are FFE0 and FFE1.",
                rows: [
                    uuidRow("Service UUID", placeholder: "FFE0",
                            read: { settings.serviceUUID }, write: { settings.serviceUUID = $0 }),
                    uuidRow("Characteristic UUID", placeholder: "FFE1",
                            read: { settings.characteristicUUID }, write: { settings.characteristicUUID = $0 }),
                    numberRow("Connect timeout (seconds)", range: 5...60, apply: .nothing,
                              read: { settings.connectTimeout }, write: { settings.connectTimeout = $0 }),
                    .resetBluetooth,
                ])
    }

    // MARK: Changes

    private func applyChange(_ apply: Apply) {
        switch apply {
        case .dexcom:
            reloadDexcom(completion: nil)
        case .bluetooth:
            Bhelper?.restartConnection()
        case .nothing:
            break
        }
    }

    /// builds a new Dexcom client with the saved login. The login waits for the network, so it runs off the main thread.
    private func reloadDexcom(completion: ((Bool) -> Void)?) {
        DispatchQueue.global(qos: .utility).async {
            let client = Dexcom()
            let loggedIn = client.session_id.flatMap { UUID(uuidString: $0) } != nil
            DispatchQueue.main.async {
                dexcom = client
                completion?(loggedIn)
            }
        }
    }

    private func testLogin() {
        reloadDexcom { [weak self] loggedIn in
            self?.showMessage(loggedIn ? "Logged in to Dexcom Share."
                                       : "Could not log in to Dexcom Share. Check the username, password and region.")
        }
    }

    private func confirmResetBluetooth() {
        let alert = UIAlertController(title: "Reset the Bluetooth settings?",
                                      message: "The Dexcom login is kept.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Reset", style: .destructive) { [weak self] _ in
            AppSettings.shared.resetBluetoothSettings()
            self?.tableView.reloadData()
            Bhelper?.restartConnection()
        })
        present(alert, animated: true)
    }

    private func showMessage(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: UITableViewDataSource

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        sections[section].footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch sections[indexPath.section].rows[indexPath.row] {
        case .text(let row):
            let cell = tableView.dequeueReusableCell(withIdentifier: SettingsTextCell.reuseID, for: indexPath) as! SettingsTextCell
            cell.configure(title: row.title, placeholder: row.placeholder, text: row.value(),
                           isSecret: row.isSecret, keyboard: row.keyboard)
            cell.onEndEditing = { [weak self, weak cell] text in
                guard let self = self, let cell = cell else { return }
                if let error = row.save(text) {
                    self.showMessage(error)
                    cell.setText(row.value())
                }
                else {
                    self.applyChange(row.apply)
                }
            }
            return cell
        case .toggle(let row):
            let cell = tableView.dequeueReusableCell(withIdentifier: SettingsToggleCell.reuseID, for: indexPath) as! SettingsToggleCell
            cell.configure(title: row.title, isOn: row.isOn())
            cell.onChange = { [weak self] isOn in
                row.write(isOn)
                self?.applyChange(row.apply)
            }
            return cell
        case .testLogin:
            let cell = tableView.dequeueReusableCell(withIdentifier: "button", for: indexPath)
            cell.textLabel?.text = "Test Dexcom login"
            cell.textLabel?.textColor = .systemBlue
            return cell
        case .resetBluetooth:
            let cell = tableView.dequeueReusableCell(withIdentifier: "button", for: indexPath)
            cell.textLabel?.text = "Reset Bluetooth settings"
            cell.textLabel?.textColor = .systemRed
            return cell
        }
    }

    // MARK: UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch sections[indexPath.section].rows[indexPath.row] {
        case .testLogin:
            testLogin()
        case .resetBluetooth:
            confirmResetBluetooth()
        case .text, .toggle:
            break
        }
    }
}

/// a title above a text field, saved when the field loses focus.
/// Secret fields show one asterisk per character, the eye button shows the real text.
private final class SettingsTextCell: UITableViewCell, UITextFieldDelegate {

    static let reuseID = "text"

    var onEndEditing: ((String) -> Void)?

    private let titleLabel = UILabel()
    private let input = UITextField()
    private let eyeButton = UIButton(type: .system)

    private var isSecret = false
    private var isRevealed = false
    private var isTyping = false
    private var value = ""

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        titleLabel.font = .preferredFont(forTextStyle: .footnote)
        titleLabel.textColor = .secondaryLabel
        input.font = .preferredFont(forTextStyle: .body)
        input.autocapitalizationType = .none
        input.autocorrectionType = .no
        input.clearButtonMode = .whileEditing
        input.delegate = self
        eyeButton.setContentHuggingPriority(.required, for: .horizontal)
        eyeButton.addTarget(self, action: #selector(toggleReveal), for: .touchUpInside)
        let inputRow = UIStackView(arrangedSubviews: [input, eyeButton])
        inputRow.axis = .horizontal
        inputRow.spacing = 8
        let stack = UIStackView(arrangedSubviews: [titleLabel, inputRow])
        stack.axis = .vertical
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func configure(title: String, placeholder: String, text: String, isSecret: Bool, keyboard: UIKeyboardType) {
        titleLabel.text = title
        input.placeholder = placeholder
        input.keyboardType = keyboard
        self.isSecret = isSecret
        isRevealed = false
        eyeButton.isHidden = !isSecret
        value = text
        showValue()
    }

    /// replaces the value shown and kept by the cell
    func setText(_ text: String) {
        value = text
        showValue()
    }

    /// the real value while the user is typing or the eye is open, otherwise one asterisk per character
    private func showValue() {
        if !isSecret || isRevealed || isTyping {
            input.text = value
        }
        else {
            input.text = String(repeating: "*", count: value.count)
        }
        eyeButton.setImage(UIImage(systemName: isRevealed ? "eye.slash" : "eye"), for: .normal)
        eyeButton.accessibilityLabel = isRevealed ? "Hide value" : "Show value"
    }

    @objc private func toggleReveal() {
        isRevealed.toggle()
        showValue()
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        isTyping = true
        showValue()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        isTyping = false
        value = textField.text ?? ""
        showValue()
        onEndEditing?(value)
    }
}

/// a title with a switch
private final class SettingsToggleCell: UITableViewCell {

    static let reuseID = "toggle"

    var onChange: ((Bool) -> Void)?

    private let toggle = UISwitch()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        accessoryView = toggle
        toggle.addTarget(self, action: #selector(toggled), for: .valueChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func configure(title: String, isOn: Bool) {
        textLabel?.text = title
        toggle.isOn = isOn
    }

    @objc private func toggled() {
        onChange?(toggle.isOn)
    }
}
