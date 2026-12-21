# A device (the phone's browser) that turned the Market Reminder on. The
# endpoint is the push service's address for that device; the keys encrypt
# what is sent to it.
class PushSubscription < ApplicationRecord
  validates :endpoint, presence: true, uniqueness: true, format: { with: %r{\Ahttps://\S+\z}, allow_blank: true }
  validates :p256dh_key, :auth_key, presence: true
end
