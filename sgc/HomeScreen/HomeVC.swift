//
//  ViewController.swift
//  sgc
//
//  Created by roey ben arieh on 07/08/2022.
//

import UIKit

var MinutesToScheduleWarning = 20 //this var represent when the app tell the user a long time has passed from last schedule
class HomeVC: UIViewController {
    
    //MARK: UI
    let lastInjection = UILabel()
    
    let lastSchedule = UILabel()
    
    let cgmLabel = UILabel()
    
    let currentTimeLabel = UILabel()
    
    var glucoseTimer: Timer?
    
    let glucoseGraph = GlucoseGraphView()
    
    
    //MARK: Variables
    var lastScheduleTime: Date! = Date()
    
    
    //MARK: Viewcontroller datasource
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        buildLayout()
        NotificationCenter.default.addObserver(self, selector: #selector(injectionConfirmed(notification:)), name: NSNotification.Name.init(rawValue: "InjectionConfirmation"), object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(changeLastSchedule(notification:)), name: NSNotification.Name.init(rawValue: "doneSchedule"), object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(didBecomeActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    private func buildLayout() {
        cgmLabel.text = "CGM: loading..."
        cgmLabel.textAlignment = .center
        let cgmStack = UIStackView(arrangedSubviews: [cgmLabel, currentTimeLabel])
        cgmStack.axis = .vertical

        lastSchedule.text = "last schedule:None"
        lastInjection.text = "last Injection: None"
        let timeStack = UIStackView(arrangedSubviews: [lastSchedule, lastInjection])
        timeStack.axis = .vertical
        timeStack.alignment = .center

        let stack = UIStackView(arrangedSubviews: [cgmStack, timeStack])
        stack.axis = .vertical
        stack.alignment = .center
        stack.distribution = .fillEqually
        stack.spacing = 40
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        glucoseGraph.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(glucoseGraph)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            glucoseGraph.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            glucoseGraph.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),
            glucoseGraph.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16),
            glucoseGraph.heightAnchor.constraint(equalToConstant: 200),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshGlucose()
        glucoseTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refreshGlucose()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        glucoseTimer?.invalidate()
        glucoseTimer = nil
    }

    ///reads the latest CGM value off the main thread, the Dexcom client blocks while it waits for the network
    private func refreshGlucose() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let reading = dexcom?.getLatestGlucoseReading()
            let history = dexcom?.getGlucoseReadings(minutes: 180, maxCount: 288) ?? []
            DispatchQueue.main.async { [weak self] in
                self?.showGlucose(reading)
                self?.glucoseGraph.readings = history
            }
        }
    }

    private func showGlucose(_ reading: glucoseReading?) {
        if let reading = reading {
            cgmLabel.text = "CGM: \(reading.value) mg/dL \(reading.trendArrow)"
        }
        else {
            cgmLabel.text = "CGM: no reading"
        }
        currentTimeLabel.text = "checked " + getstrTime()
    }

    @objc func didBecomeActive() {
        refreshGlucose()
        let diffComponents = Calendar.current.dateComponents([.minute], from: lastScheduleTime, to: Date())
        //checking whether the minimum time between injection has passed
        if diffComponents.minute! > MinutesToScheduleWarning{
            lastSchedule.textColor = UIColor.systemRed
        }
        else{
            lastSchedule.textColor = UIColor.systemGreen
        }
    }

    @objc func injectionConfirmed(notification:NSNotification){
        //ignore the message, it has to be confirmation beacuse that's the only message type the arduino can send
        
        if let info = notification.userInfo{
            let amount = info["injectionAmount"] as! Int
            
            //making the ui change only in the main thread!!
            DispatchQueue.main.async { [weak self] in
                self?.lastInjection.text = "last Injection: " + getstrTime() + " - " + injectionIntegetToString(amount: amount)
            }
        }
    }
    
    @objc func changeLastSchedule(notification:NSNotification){
        lastScheduleTime = Date()
        if let info = notification.userInfo{
            //making the ui change only in the main thread!!
            DispatchQueue.main.async { [weak self] in
                self?.lastSchedule.textColor = UIColor.systemGreen
                self?.lastSchedule.text = (info["text"] as? String)! + getstrTime(date: self!.lastScheduleTime)
            }
        }
    }
}

