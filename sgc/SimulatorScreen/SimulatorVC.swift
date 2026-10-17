//
//  SimulatorVC.swift
//  sgc
//
//  Created by roey ben arieh on 07/08/2022.
//

import UIKit
import AudioToolbox

class SimulatorVC: UIViewController {
    
    //MARK: ViewController
    override func viewDidLoad() {
        super.viewDidLoad()
        buildLayout()

        // Do any additional setup after loading the view.
    }
    
    
    private func buildLayout() {
        let symbolConfiguration = UIImage.SymbolConfiguration(scale: .large).applying(UIImage.SymbolConfiguration(weight: .black))
        
        var upConfiguration = UIButton.Configuration.plain()
        upConfiguration.image = UIImage(systemName: "arrow.up", withConfiguration: symbolConfiguration)
        let up = makeButton(upConfiguration, action: #selector(ClickUp(_:)))
        
        var middleConfiguration = UIButton.Configuration.plain()
        middleConfiguration.title = "OK"
        middleConfiguration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.boldSystemFont(ofSize: 31)
            return outgoing
        }
        let middle = makeButton(middleConfiguration, action: #selector(ClickMiddle(_:)))
        
        var downConfiguration = UIButton.Configuration.plain()
        downConfiguration.image = UIImage(systemName: "arrow.down", withConfiguration: symbolConfiguration)
        let down = makeButton(downConfiguration, action: #selector(ClickDown(_:)))
        
        let stack = UIStackView(arrangedSubviews: [up, middle, down])
        stack.axis = .vertical
        stack.spacing = 100
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        var wakeUpConfiguration = UIButton.Configuration.tinted()
        wakeUpConfiguration.title = "turn device on/off"
        let wakeUp = makeButton(wakeUpConfiguration, action: #selector(ClickWakeUp(_:)))
        
        view.addSubview(stack)
        view.addSubview(wakeUp)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -21),
            stack.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            safeArea.trailingAnchor.constraint(equalTo: stack.trailingAnchor),
            wakeUp.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            safeArea.bottomAnchor.constraint(equalTo: wakeUp.bottomAnchor, constant: 20),
        ])
    }
    
    private func makeButton(_ configuration: UIButton.Configuration, action: Selector) -> UIButton {
        let button = UIButton(configuration: configuration, primaryAction: nil)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }
    
    //MARK: Actions
    
    @objc func ClickUp(_ sender: Any) {
        Bhelper.sendMessage(message:pressUp)
        AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) { }
    }
    
    
    @objc func ClickMiddle(_ sender: Any) {
        Bhelper.sendMessage(message:pressMiddle)
        AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) { }
    }
    
    
    @objc func ClickDown(_ sender: Any) {
        Bhelper.sendMessage(message:pressDown)
        AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) { }
    }
    
    @objc func ClickWakeUp(_ sender: Any) {
        Bhelper.sendMessage(message:wakeUp)
        AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) { }
    }
    
}
