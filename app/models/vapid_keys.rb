# The key pair that signs every Web Push, so the push service knows it comes
# from this app. The phone subscribes with the public key; if the keys
# changed, every device would have to turn the Market Reminder on again.
#
# Like secret_key_base (see config/environments/production.rb), the keys are
# generated on first use into storage/, the Docker volume, so they survive
# rebuilds and go along with every backup. Keys under vapid: in Rails
# credentials win when present.
module VapidKeys
  extend self

  def public_key
    keys.fetch(:public_key)
  end

  def private_key
    keys.fetch(:private_key)
  end

  private
    def keys
      @keys ||= Rails.application.credentials.vapid&.slice(:public_key, :private_key).presence || stored_keys
    end

    def stored_keys
      generate_file unless file.exist?
      JSON.parse(file.read, symbolize_names: true)
    end

    # Written aside and linked into place, so a process reading at the same
    # time never sees half a file and two processes never write different keys.
    def generate_file
      key = WebPush.generate_key
      draft = file.sub_ext(".#{Process.pid}.tmp")
      File.write(draft, { public_key: key.public_key, private_key: key.private_key }.to_json, perm: 0o600)
      File.link(draft, file)
    rescue Errno::EEXIST
      # Another process generated them first.
    ensure
      File.delete(draft) if draft&.exist?
    end

    def file
      Rails.root.join("storage/vapid_keys.json")
    end
end
