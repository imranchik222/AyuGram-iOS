import UIKit

public final class CustomModMenuController: UITableViewController {
    private enum Section: Int, CaseIterable {
        case premium
        case profileData
        case gifts
        case reset
    }

    private let manager = CustomVisualManager.shared

    public init() {
        super.init(style: .insetGrouped)
        self.title = "Visual Mod"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "Cell")
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .close,
            target: self,
            action: #selector(closeTapped)
        )
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    // MARK: - UITableViewDataSource

    public override func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    public override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section) {
        case .premium: return "Статус"
        case .profileData: return "Баланс и номер"
        case .gifts: return "Коллекционные подарки"
        case .reset, .none: return nil
        }
    }

    public override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section) {
        case .premium: return 1
        case .profileData: return 2
        case .gifts: return manager.collectibleGifts.count + 1
        case .reset: return 1
        case .none: return 0
        }
    }

    public override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "Cell")
        cell.accessoryView = nil
        cell.accessoryType = .none

        switch Section(rawValue: indexPath.section) {
        case .premium:
            cell.textLabel?.text = "Telegram Premium"
            cell.selectionStyle = .none
            let toggle = UISwitch()
            toggle.isOn = manager.isFakePremiumEnabled
            toggle.addTarget(self, action: #selector(premiumToggled(_:)), for: .valueChanged)
            cell.accessoryView = toggle

        case .profileData:
            if indexPath.row == 0 {
                cell.textLabel?.text = "Баланс"
                cell.detailTextLabel?.text = manager.customBalance
            } else {
                cell.textLabel?.text = "Виртуальный номер"
                cell.detailTextLabel?.text = manager.virtualNumber
            }
            cell.accessoryType = .disclosureIndicator

        case .gifts:
            let gifts = manager.collectibleGifts
            if indexPath.row < gifts.count {
                let gift = gifts[indexPath.row]
                cell.textLabel?.text = gift.title
                cell.detailTextLabel?.text = gift.model
                cell.selectionStyle = .none
            } else {
                cell.textLabel?.text = "Добавить подарок"
                cell.textLabel?.textColor = .systemBlue
            }

        case .reset:
            cell.textLabel?.text = "Сбросить настройки"
            cell.textLabel?.textColor = .systemRed
            cell.textLabel?.textAlignment = .center

        case .none:
            break
        }

        return cell
    }

    // MARK: - UITableViewDelegate

    public override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        switch Section(rawValue: indexPath.section) {
        case .profileData:
            if indexPath.row == 0 {
                promptTextInput(
                    title: "Кастомный баланс",
                    currentValue: manager.customBalance,
                    placeholder: "Например: 10000"
                ) { [weak self] value in
                    self?.manager.customBalance = value
                    tableView.reloadRows(at: [indexPath], with: .automatic)
                }
            } else {
                promptTextInput(
                    title: "Виртуальный номер",
                    currentValue: manager.virtualNumber,
                    placeholder: "+888 1234 5678"
                ) { [weak self] value in
                    self?.manager.virtualNumber = value
                    tableView.reloadRows(at: [indexPath], with: .automatic)
                }
            }

        case .gifts:
            if indexPath.row == manager.collectibleGifts.count {
                promptAddGift()
            }

        case .reset:
            manager.resetAll()
            tableView.reloadData()

        case .premium, .none:
            break
        }
    }

    public override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        Section(rawValue: indexPath.section) == .gifts && indexPath.row < manager.collectibleGifts.count
    }

    public override func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        if editingStyle == .delete, Section(rawValue: indexPath.section) == .gifts {
            manager.removeGift(at: indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .automatic)
        }
    }

    // MARK: - Actions & Alerts

    @objc private func premiumToggled(_ sender: UISwitch) {
        manager.isFakePremiumEnabled = sender.isOn
    }

    private func promptTextInput(
        title: String,
        currentValue: String,
        placeholder: String,
        onSave: @escaping (String) -> Void
    ) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = currentValue
            field.placeholder = placeholder
        }
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Сохранить", style: .default) { _ in
            if let text = alert.textFields?.first?.text, !text.isEmpty {
                onSave(text)
            }
        })
        present(alert, animated: true)
    }

    private func promptAddGift() {
        let alert = UIAlertController(title: "Новый подарок", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Название (напр. Plush Pepe)" }
        alert.addTextField { $0.placeholder = "Модель / номер (напр. #123)" }
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Добавить", style: .default) { [weak self] _ in
            guard let self,
                  let title = alert.textFields?[0].text, !title.isEmpty,
                  let model = alert.textFields?[1].text, !model.isEmpty else { return }
            self.manager.addGift(title: title, model: model)
            self.tableView.reloadSections(IndexSet(integer: Section.gifts.rawValue), with: .automatic)
        })
        present(alert, animated: true)
    }
}
