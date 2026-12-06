import Flutter
import UIKit
import CoreLocation
import MapKit
import Security
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var locationHandler: LocationHandler?
  private var pushSink: FlutterEventSink?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let url = launchOptions?[.url] as? URL {
      DeepLinkStreamHandler.pendingLink = url.absoluteString
    }
    if let payload = launchOptions?[.remoteNotification] as? [AnyHashable: Any],
       let deepLink = payload["deep_link"] as? String {
      DeepLinkStreamHandler.pendingLink = deepLink
    }
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    let keychain = KeychainChannel()
    FlutterMethodChannel(name: "serveeasy/keychain", binaryMessenger: controller.binaryMessenger)
      .setMethodCallHandler(keychain.handle)

    locationHandler = LocationHandler(messenger: controller.binaryMessenger)
    FlutterMethodChannel(name: "serveeasy/location", binaryMessenger: controller.binaryMessenger)
      .setMethodCallHandler(locationHandler!.handle)

    let pushChannel = FlutterEventChannel(name: "serveeasy/push", binaryMessenger: controller.binaryMessenger)
    pushChannel.setStreamHandler(PushStreamHandler())

    FlutterMethodChannel(name: "serveeasy/push", binaryMessenger: controller.binaryMessenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "requestPermission":
          UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
              result(granted)
              if granted {
                application.registerForRemoteNotifications()
              }
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }

    FlutterEventChannel(name: "serveeasy/deep_links", binaryMessenger: controller.binaryMessenger)
      .setStreamHandler(DeepLinkStreamHandler())

    controller.registrar(forPlugin: "ServeEasyMap")?
      .register(MapViewFactory(messenger: controller.binaryMessenger),
                withId: "serveeasy/map")

    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(_ app: UIApplication, open url: URL,
                            options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
    DeepLinkStreamHandler.pendingLink = url.absoluteString
    NotificationCenter.default.post(name: NSNotification.Name("ServeEasyDeepLink"),
                                    object: url.absoluteString)
    return super.application(app, open: url, options: options)
  }

  override func application(_ application: UIApplication,
                            didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    NotificationCenter.default.post(name: NSNotification.Name("ServeEasyDeviceToken"), object: token)
  }

  override func application(_ application: UIApplication,
                            didFailToRegisterForRemoteNotificationsWithError error: Error) {
    NSLog("Remote notification registration failed")
  }

  override func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       willPresent notification: UNNotification,
                                       withCompletionHandler completionHandler:
                                       @escaping (UNNotificationPresentationOptions) -> Void) {
    NotificationCenter.default.post(name: NSNotification.Name("ServeEasyPush"),
                                    object: notification.request.content.userInfo)
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }

  override func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       didReceive response: UNNotificationResponse,
                                       withCompletionHandler completionHandler: @escaping () -> Void) {
    NotificationCenter.default.post(name: NSNotification.Name("ServeEasyPush"),
                                    object: response.notification.request.content.userInfo)
    completionHandler()
  }
}

final class KeychainChannel {
  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "saveToken":
      guard let token = (call.arguments as? [String: Any])?["token"] as? String else {
        result(FlutterError(code: "KEYCHAIN_ERROR", message: "Missing token", details: nil)); return
      }
      result(save(token))
    case "readToken":
      result(read())
    case "deleteToken":
      result(delete())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func save(_ token: String) -> Any? {
    delete()
    let data = Data(token.utf8)
    let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: "com.serveeasy.tokens",
                                kSecAttrAccount as String: "jwt",
                                kSecValueData as String: data,
                                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
    return SecItemAdd(query as CFDictionary, nil) == errSecSuccess ? nil : FlutterError(code: "KEYCHAIN_ERROR", message: "Unable to save token", details: nil)
  }

  private func read() -> Any? {
    let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: "com.serveeasy.tokens",
                                kSecAttrAccount as String: "jwt",
                                kSecReturnData as String: true,
                                kSecMatchLimit as String: kSecMatchLimitOne]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
          let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  private func delete() -> Any? {
    let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: "com.serveeasy.tokens",
                                kSecAttrAccount as String: "jwt"]
    SecItemDelete(query as CFDictionary)
    return nil
  }
}

final class LocationHandler: NSObject, CLLocationManagerDelegate, FlutterStreamHandler {
  private let manager = CLLocationManager()
  private var eventSink: FlutterEventSink?
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
    manager.delegate = self
    let event = FlutterEventChannel(name: "serveeasy/location/events", binaryMessenger: messenger)
    event.setStreamHandler(self)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "requestPermission":
      manager.requestWhenInUseAuthorization()
      result(nil)
    case "currentLocation":
      switch authorizationStatus {
      case .denied, .restricted:
        result(FlutterError(code: "PERMISSION_DENIED", message: "Location permission denied", details: nil))
      default:
        guard let location = manager.location else {
          manager.requestLocation()
          result(FlutterError(code: "LOCATION_UNAVAILABLE", message: "Location unavailable", details: nil))
          return
        }
        result(["latitude": location.coordinate.latitude, "longitude": location.coordinate.longitude])
      }
    case "stopUpdates":
      manager.stopUpdatingLocation()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    manager.startUpdatingLocation()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    manager.stopUpdatingLocation()
    eventSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.last else { return }
    eventSink?(["latitude": location.coordinate.latitude, "longitude": location.coordinate.longitude])
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    eventSink?(FlutterError(code: "LOCATION_UNAVAILABLE", message: "Location unavailable", details: nil))
  }

  private var authorizationStatus: CLAuthorizationStatus {
    if #available(iOS 14.0, *) {
      return manager.authorizationStatus
    }
    return CLLocationManager.authorizationStatus()
  }

  private func handleAuthorizationChange(_ status: CLAuthorizationStatus) {
    if status == .denied || status == .restricted {
      eventSink?(FlutterError(code: "PERMISSION_DENIED", message: "Location permission denied", details: nil))
    }
  }

  // iOS 14+
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    handleAuthorizationChange(authorizationStatus)
  }

  // iOS 13 (not called on iOS 14+ when the method above is implemented)
  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    handleAuthorizationChange(status)
  }
}

final class PushStreamHandler: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var observer: NSObjectProtocol?
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    observer = NotificationCenter.default.addObserver(forName: NSNotification.Name("ServeEasyPush"), object: nil, queue: .main) { [weak self] notification in
      self?.sink?(notification.object)
    }
    return nil
  }
  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    sink = nil
    return nil
  }
}

final class DeepLinkStreamHandler: NSObject, FlutterStreamHandler {
  static var pendingLink: String?
  private var sink: FlutterEventSink?
  private var observer: NSObjectProtocol?
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    // Deliver a link that arrived before Flutter started listening (cold start).
    if let pending = Self.pendingLink {
      events(pending)
      Self.pendingLink = nil
    }
    observer = NotificationCenter.default.addObserver(
      forName: NSNotification.Name("ServeEasyDeepLink"),
      object: nil,
      queue: .main
    ) { [weak self] notification in
      guard let self, let link = notification.object as? String else { return }
      self.sink?(link)
      Self.pendingLink = nil
    }
    return nil
  }
  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    sink = nil
    return nil
  }
}

final class MapViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    MapPlatformView(frame: frame, viewIdentifier: viewId, arguments: args, messenger: messenger)
  }
}

final class MapPlatformView: NSObject, FlutterPlatformView, MKMapViewDelegate {
  private let mapView = MKMapView()
  private let methodChannel: FlutterMethodChannel
  init(frame: CGRect, viewIdentifier: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    methodChannel = FlutterMethodChannel(name: "serveeasy/map/\(viewIdentifier)", binaryMessenger: messenger)
    super.init()
    mapView.frame = frame
    mapView.delegate = self
    mapView.showsUserLocation = true
    let center = CLLocationCoordinate2D(latitude: 27.7172, longitude: 85.3240)
    mapView.setRegion(MKCoordinateRegion(center: center, latitudinalMeters: 5000, longitudinalMeters: 5000), animated: false)
    let providers = [CLLocationCoordinate2D(latitude: 27.7172, longitude: 85.3240),
                     CLLocationCoordinate2D(latitude: 27.7215, longitude: 85.3188),
                     CLLocationCoordinate2D(latitude: 27.7120, longitude: 85.3295)]
    for coordinate in providers {
      let annotation = MKPointAnnotation()
      annotation.coordinate = coordinate
      mapView.addAnnotation(annotation)
    }
  }
  func view() -> UIView { mapView }

  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
    guard let coordinate = view.annotation?.coordinate else { return }
    methodChannel.invokeMethod("providerSelected", arguments: [
      "latitude": coordinate.latitude,
      "longitude": coordinate.longitude,
    ])
  }
}
