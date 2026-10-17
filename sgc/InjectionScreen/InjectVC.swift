//
//  InjectViewController.swift
//  sgc
//
//  Created by roey ben arieh on 07/08/2022.
//

import UIKit
import AudioToolbox

class InjectVC: UIViewController {
    
    //MARK: UI
    
    let Status = UILabel()
    
    let InjectionAmount = UILabel()
    //MARK: UIView
    
    var circle: UIImageView! = nil
    
    //MARK: variable
    
    ///if in the middle of injection
    var busy: Bool = false
    
    ///represent the amount of inuslin the user want to inject
    private var amount: Int{
        get{
            return amountInt
        }
        set(newAmount){
            if !busy{
                ///changing the Int representation of amount
                amountInt = newAmount
                ///changing the String representation of amount
                InjectionAmount.text = injectionIntegetToString(amount:amountInt)
            }
        }
    }
    private var amountInt: Int = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        buildLayout()
        //initializing the circle
        circle = UIImageView(frame: CGRect(x: view.center.x, y: view.center.y, width: 1, height: 1))
        circle.backgroundColor = UIColor.systemMint
        circle.layer.cornerRadius = circle.frame.size.width/2
        view.insertSubview(circle, belowSubview: Status)
        // get notifiction when a injection has confirmed
        NotificationCenter.default.addObserver(self, selector: #selector(injectionConfirmed(notification:)), name: NSNotification.Name.init(rawValue: "InjectionConfirmation"), object: nil)
    }
    
    
    private func buildLayout() {
        Status.text = "Status: waiting for command"
        Status.textAlignment = .center
        Status.font = UIFont.systemFont(ofSize: 20)
        Status.textColor = UIColor.systemBlue
        Status.translatesAutoresizingMaskIntoConstraints = false
        
        InjectionAmount.text = "0.0"
        InjectionAmount.textAlignment = .center
        InjectionAmount.font = UIFont.systemFont(ofSize: 40)
        
        let presets = UIStackView(arrangedSubviews: [
            makeButton(title: "1.0", style: .gray(), fontSize: 30, action: #selector(presetOne(_:))),
            makeButton(title: "2.0", style: .gray(), fontSize: 30, action: #selector(presetTwo(_:))),
            makeButton(title: "3.0", style: .gray(), fontSize: 31, action: #selector(presetThree(_:))),
        ])
        presets.distribution = .fillEqually
        presets.spacing = 15
        
        let manual = UIStackView(arrangedSubviews: [
            makeButton(title: "-", style: .tinted(), fontSize: 35, action: #selector(ClickMinus(_:))),
            InjectionAmount,
            makeButton(title: "+", style: .tinted(), fontSize: 35, action: #selector(ClickPlus(_:))),
        ])
        manual.distribution = .fillEqually
        manual.spacing = 22
        
        let inject = makeButton(title: "Inject", style: .filled(), fontSize: 45, action: #selector(Inject(_:)))
        
        let stack = UIStackView(arrangedSubviews: [presets, manual, inject])
        stack.axis = .vertical
        stack.spacing = 50
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(Status)
        view.addSubview(stack)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 15),
            safeArea.trailingAnchor.constraint(equalTo: stack.trailingAnchor, constant: 16),
            Status.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            Status.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            safeArea.bottomAnchor.constraint(equalTo: Status.bottomAnchor, constant: 15),
        ])
    }
    
    private func makeButton(title: String, style: UIButton.Configuration, fontSize: CGFloat, action: Selector) -> UIButton {
        var configuration = style
        configuration.title = title
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: fontSize)
            return outgoing
        }
        let button = UIButton(configuration: configuration, primaryAction: nil)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }
    
    //MARK: Actions
    
    
    @objc func presetOne(_ sender: Any) {
        amount = 10
    }
    
    @objc func presetTwo(_ sender: Any) {
        amount = 20
    }
    
    @objc func presetThree(_ sender: Any) {
        amount = 30
    }
    
    //the -/+ buttons
    
    @objc func ClickMinus(_ sender: Any) {
        if amount > 0{
            amount -= 1
        }
    }
    
    @objc func ClickPlus(_ sender: Any) {
        if amount < 50{
            amount += 1
        }
    }
    
    //injection button
    @objc func Inject(_ sender: Any) {
        if !busy && amount > 0{
            busy = true
            changeStatus(status: InjectionAmount.text! + " injection in progress")
            Bhelper.sendInjection(amount: amount)
            sentInjectionIndicator()
        }
        else{// can't inject yet - making a vibration
            AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) { }
        }
    }
    
    //MARK: functions
    //change the status label
    func changeStatus(status:String){
        self.Status.text = "Status: "+status
    }
    
    // injection message got confirmed
    @objc func injectionConfirmed(notification:NSNotification){
        if UIApplication.shared.applicationState == .active {
            succesfulInjectionIndicator(animate: true)
            sleep(1) //wait 5 seconds
        }
        else{
            succesfulInjectionIndicator(animate: false)
        }
        //return to the beggining state
        self.changeStatus(status: "waiting for command")
        self.busy = false
    }
    //indicate the user he touched the injec button
    func sentInjectionIndicator(){
        UIView.animate(withDuration: 5, delay: 0, options: [], animations: {
            let maxstretch = max(self.view.frame.size.height, self.view.frame.size.width) * 6
            self.circle.transform = CGAffineTransform(scaleX: maxstretch, y: maxstretch)
        })
    }
    func succesfulInjectionIndicator(animate:Bool = true){
        //if the injection was a part of automation the circle would never become large, and as a result the if statement below wont let it change the circle
        if self.circle.transform != CGAffineTransform.identity{ //check if need to change the circle
            //if the user made the injection manualy there are two posibilites:
            //1: he is still on the app and the indicator will be animated
            //2: he closed the app and the indicator wont be animated(but the circle still going to change to small)
            if animate{
                UIView.animate(withDuration: 5, delay: 0, options: [], animations: {
                    self.circle.transform = CGAffineTransform.identity
                })
            }
            else{
                self.circle.transform = CGAffineTransform.identity
            }
        }
    }
}
func injectionIntegetToString(amount:Int!) -> String{
    if amount == nil{
        return "??"
    }
    var amountStr = String(amount)
    if amount < 10{
        amountStr = "0." + amountStr
    }
    else{
        amountStr.insert(".", at: amountStr.index(before: amountStr.endIndex))
    }
    return amountStr
}
