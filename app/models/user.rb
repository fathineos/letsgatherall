class User < ApplicationRecord
  # Invitees are Users without a password, so the built-in validations are off
  # and password rules are enforced below only when a password is being set.
  has_secure_password validations: false

  # Used to compare against a real bcrypt digest when the login matches no
  # account, so response time doesn't reveal whether an account exists.
  DUMMY_DIGEST = BCrypt::Password.create("dummy", cost: BCrypt::Engine.cost).freeze

  has_many :sessions, dependent: :destroy
  has_many :created_events, class_name: "Event", foreign_key: :creator_id, dependent: :nullify
  has_many :event_administrations, dependent: :destroy
  has_many :administered_events, through: :event_administrations, source: :event
  has_many :invitations, foreign_key: :invitee_id, dependent: :destroy
  has_many :sent_invitations, class_name: "Invitation", foreign_key: :inviter_id, dependent: :destroy
  has_many :teams, foreign_key: :owner_id, dependent: :destroy
  has_many :team_memberships, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }
  # Phone numbers are entered however people write them; separators are dropped.
  normalizes :phone, with: ->(phone) { phone.gsub(/[\s\-().]/, "").presence }
  normalizes :username, with: ->(username) { username.strip.downcase.presence }

  PHONE_FORMAT = /\A\d{10}\z/

  # Invitees can be reached by email or by phone, so either is enough.
  validates :email, presence: true, unless: :phone?
  validates :email, uniqueness: true, allow_nil: true
  validates :email, presence: true, on: :registration
  validates :phone, format: { with: PHONE_FORMAT, message: "must be exactly 10 digits" },
                    uniqueness: true, allow_nil: true
  validates :username, uniqueness: true, allow_nil: true,
                       format: { with: /\A[a-z0-9_]{3,30}\z/, message: "can only contain letters, numbers and underscores (3-30 characters)" }
  validates :username, :name, presence: true, on: :registration
  validates :password, presence: true, on: %i[registration password_reset]
  validates :password, length: { minimum: 8, maximum: 72 }, confirmation: true, allow_nil: true

  # Creates an account. An email that already exists as a password-less invitee
  # record is claimed, so earlier invitations carry over to the new account.
  def self.register(attributes)
    attributes = attributes.to_h.symbolize_keys
    phone = normalize_value_for(:phone, attributes[:phone].to_s)
    invitee = find_by(email: attributes[:email].to_s) || (phone && find_by(phone: phone))

    user = invitee&.password_digest.nil? && invitee ? invitee : new
    user.assign_attributes(attributes)
    user.save(context: :registration)
    user
  end

  # Finds a user by email or username and checks the password.
  def self.authenticate_by_login(login, password)
    login = login.to_s.strip.downcase
    user = find_by(email: login) || find_by(username: login)

    if user&.password_digest.present?
      user.authenticate(password.to_s)
    else
      BCrypt::Password.new(DUMMY_DIGEST).is_password?(password.to_s)
      nil
    end
  end

  # Users whose username, name, email or phone contains the text.
  scope :matching, ->(text) {
    pattern = "%#{sanitize_sql_like(text.to_s.strip.downcase)}%"
    where("LOWER(username) LIKE :p ESCAPE '\\' OR LOWER(name) LIKE :p ESCAPE '\\' OR LOWER(email) LIKE :p ESCAPE '\\' OR phone LIKE :p ESCAPE '\\'", p: pattern)
  }

  # The user with this email address or 10-digit phone number, who is created
  # without a password when unknown. Nil when the text is neither.
  def self.find_or_create_by_contact(contact)
    phone = normalize_value_for(:phone, contact.to_s)

    if URI::MailTo::EMAIL_REGEXP.match?(contact.to_s)
      create_with(name: nil).find_or_create_by!(email: contact)
    elsif phone&.match?(PHONE_FORMAT)
      find_or_create_by!(phone: phone)
    end
  end

  # Events the user created or co-administers.
  def managed_events
    Event.where(creator_id: id).or(Event.where(id: event_administrations.select(:event_id)))
  end

  # How to refer to the user when all that's known is how to reach them.
  def contact
    email.presence || phone
  end

  def password_set?
    password_digest.present?
  end
end
