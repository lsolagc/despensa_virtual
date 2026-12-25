# Delivers a Market Reminder to a device through its browser's push service
# (Firebase Cloud Messaging for Chrome on Android), signed with the app's
# VAPID keys.
class MarketReminder::WebPushDelivery
  # Who runs the app, for the push service. It needs a contact address but
  # never writes to it.
  SUBJECT = "mailto:despensa@example.com"

  # Returns :delivered, or :gone when the push service no longer knows the
  # device (the user turned notifications off or reinstalled the app).
  def deliver(subscription, notification)
    WebPush.payload_send(
      message: notification.to_h.to_json,
      endpoint: subscription.endpoint,
      p256dh: subscription.p256dh_key,
      auth: subscription.auth_key,
      vapid: { subject: SUBJECT, public_key: VapidKeys.public_key, private_key: VapidKeys.private_key },
      ttl: 1.day.to_i,
      urgency: "normal"
    )
    :delivered
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    :gone
  end
end
