class User < ApplicationRecord
  has_paper_trail

  ORGANISATION_EMPLOYEE_ROLE_NAME = 'Organisation Employee'.freeze

  include Attachable
  include Paginator
  include Scorable::User
  include Auth::User
  include Catalyst::Admin::User

  has_one_attached :profile_picture

  attr_accessor :skip_invitation

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable, :catalyst_authenticatable,
         :recoverable, :rememberable, :validatable, :omniauthable, :invitable,
         create_resource_on_invitation: true

  belongs_to :city, class_name: "Location", foreign_key: "city_id", optional: true
  has_many :otp_requests, dependent: :destroy, class_name: "Catalyst::OtpRequest"
  has_many :api_keys, dependent: :destroy
  has_many :api_tokens, dependent: :destroy, class_name: "Catalyst::ApiToken"
  has_many :game_actions, dependent: :destroy
  has_many :point_events, dependent: :destroy
  has_many :responses, class_name: "ConsultationResponse"
  has_many :shared_responses, -> { shared }, class_name: "ConsultationResponse"
  has_many :votes, class_name: "ConsultationResponseVote"
  has_many :constant_maps, as: :mappable, dependent: :destroy
  has_many :segments, -> { segment }, through: :constant_maps, source: :constant
  has_many :user_preferences, dependent: :destroy
  has_many :preferred_themes, through: :user_preferences, source: :preferable, source_type: 'Theme'
  has_many :area_of_impacts, -> { area_of_impact }, through: :user_preferences, source: :preferable, source_type: 'Constant'
  # has_many :responses

  belongs_to :organisation, counter_cache: true, optional: true
  belongs_to :ct_role, optional: true, class_name: "Catalyst::Role"

  before_validation :create_random_password, on: :create
  before_validation :set_ct_role, on: :create
  before_validation :normalize_contact_details
  before_update :reset_channel_verification

  validate :password_complexity, on: :create
  validate :check_organisation_role_only_for_employee
  validate :email_or_phone_present

  validates :phone_number, uniqueness: true, allow_blank: true
  validates :phone_number, format: { with: /\A\+\d{11,15}\z/, message: 'must include the country code' }, allow_blank: true

  # enums
  enum :role, {
    citizen: 0,
    admin: 1,
    moderator: 2,
    organisation_employee: 3
  }
  enum :status, {
    active: 0,
    disabled: 1
  }
  enum :best_rank_type, {
    national: 0,
    state: 1,
    city: 2
  }

  # store accessors
  store_accessor :notification_settings, :notify_for_new_consultation, :newsletter_subscription

  delegate :url, to: :profile_picture, prefix: true, allow_nil: true
  delegate :name, to: :ct_role, prefix: true, allow_nil: true
  delegate :name, to: :city, prefix: true, allow_nil: true

  class << self
    def attachment_types
      ["profile_picture"]
    end
  end

  scope :search_query, lambda { |query|
    return nil if query.blank?

    terms = query.downcase.split(/\s+/)
    terms = terms.map do |e|
      "#{e.gsub('*', '%').prepend('%')}%".gsub(/%+/, "%")
    end
    num_or_conds = 4
    where(
      terms.map do |_term|
        "(LOWER(users.first_name) LIKE ? OR LOWER(users.last_name) LIKE ? OR LOWER(users.email) LIKE ? OR CAST(users.phone_number AS TEXT) LIKE ?)"
      end.join(" AND "),
      *terms.map { |e| [e] * num_or_conds }.flatten
    )
  }

  scope :role_filter, lambda { |role|
    return nil unless role.present?

    where(role: role)
  }

  scope :location_filter, lambda { |location|
    return nil unless location.present?

    location_scope = [location]
    location_scope << Location.find(location).child_ids
    where(city_id: location_scope.flatten)
  }

  scope :state_filter, lambda { |state_ids|
    return all if state_ids.blank?

    joins(:city).where(locations: { parent_id: state_ids })
  }

  scope :sort_records, lambda { |sort = "created_at", sort_direction = "asc"|
    return order(id: :asc) if sort.blank?

    direction = sort_direction.to_s.casecmp('desc').zero? ? 'desc' : 'asc'
    order("#{sort} #{direction}, id asc")
  }

  scope :ct_role_filter, lambda { |role_names|
    return all unless role_names.present?

    ct_role_ids = ::Catalyst::Role.where(name: role_names).pluck(:id)
    where(ct_role_id: ct_role_ids)
  }

  scope :organisation_only, -> { where(organisation_id: Current.user&.organisation_id) }

  def self.notify_for_new_consultation_filter
    where("notification_settings->>'notify_for_new_consultation' = ?", "true")
  end

  def segment_names
    segments.map(&:name).join(", ")
  end

  def full_name
    first_name.to_s + " #{last_name}"
  end

  def find_or_generate_api_key
    live_api_key || generate_api_key
  end

  def live_api_key
    api_keys.live.last
  end

  def generate_api_key
    api_keys.create
  end

  def confirmation_url
    query = URI.encode_www_form(token: confirmation_token, callback_url: callback_url)
    URI::HTTPS.build(Rails.application.config.client_url.merge(path: "/confirm", query: query)).to_s
  end

  def is_verified
    confirmed_at.present? || phone_verified_at.present?
  end

  def email_verified
    confirmed_at.present?
  end

  def phone_verified
    phone_verified_at.present?
  end

  def email_required?
    false
  end

  def self.normalize_phone(value)
    digits = value.to_s.gsub(/\D/, '').sub(/\A0+/, '')
    return nil if digits.blank?

    digits = "91#{digits}" if digits.length == 10
    "+#{digits}"
  end

  def self.find_for_login(email: nil, phone_number: nil)
    return find_by(email: email.to_s.strip) if email.present?

    phone = normalize_phone(phone_number)
    find_by(phone_number: phone) if phone.present?
  end

  def create_account_method
    return 'Google'   if provider == 'google_oauth2'
    return 'Facebook' if provider == 'facebook'
    return 'Phone'    if phone_number.present?

    'Email'
  end

  def responses_count
    responses.count
  end

  def themes_participated_in
    responses
      .joins(consultation: :theme_maps).group('theme_maps.theme_id')
      .order('COUNT(consultation_responses.id) DESC')
      .pluck('theme_maps.theme_id').compact
      .then { |ids| Theme.where(id: ids).pluck(:name) }
      .join(', ')
  end

  def departments_engaged_in
    responses
      .joins(consultation: :department).group('departments.id')
      .order('COUNT(consultation_responses.id) DESC')
      .pluck('departments.name')
      .join(', ')
  end

  def has_preferences?
    preferred_themes.exists? || area_of_impacts.exists?
  end

  def theme_ids=(ids)
    return if ids.nil?

    self.preferred_theme_ids = ::Theme.where(id: ids).ids
  end

  def area_of_impact_ids=(ids)
    return if ids.nil?

    super(::Constant.area_of_impact.where(id: ids).ids)
  end

  def theme_response_counts
    responses.joins(consultation: :theme_maps).group('theme_maps.theme_id').count
  end

  def department_response_counts
    responses.joins(:consultation).group('consultations.department_id').count
  end

  def area_of_impact_response_counts
    responses.joins(consultation: :constant_maps)
             .where(constant_maps: { constant_id: ::Constant.area_of_impact.select(:id) })
             .group('constant_maps.constant_id')
             .count
  end

  def update_last_activity
    update last_activity_at: Date.today
  end

  def was_active_today?
    last_activity_at.today?
  end

  def format_for_csv(field_name)
    self[field_name.to_sym].present? ? self[field_name.to_sym] : "NA"
  end

  # Omnitauth related methods
  def self.create_from_facebook(info_hash, uid)
    if info_hash[:name].split.count > 1
      info_hash[:first_name] = info_hash[:name].split.first
      info_hash[:last_name] = info_hash[:name].split.last
    else
      info_hash[:first_name] = info_hash[:name]
    end
    ::User.add_fields_from_oauth(info_hash[:first_name], info_hash[:last_name], info_hash[:email], "facebook", uid, info_hash[:image])
  end

  def self.create_from_google_oauth2(info_hash, uid)
    ::User.add_fields_from_oauth(info_hash[:first_name], info_hash[:last_name], info_hash[:email], "google", uid, info_hash[:image])
  end

  def self.create_from_linkedin(info_hash, uid)
    ::User.add_fields_from_oauth(info_hash[:first_name], info_hash[:last_name], info_hash[:email], "google", uid, info_hash[:picture_url])
  end

  def self.add_fields_from_oauth(f_name, l_name, email, provider, uid, image_url)
    user = ::User.new first_name: f_name, last_name: l_name, email: email, provider: provider, uid: uid,
                      password: [*'a'..'z', *0..9, *'A'..'Z', *'!'..'?'].sample(11).join, confirmed_at: DateTime.now
    user.save!
    UserProfilePictureUploadJob.perform_later(user, image_url) if image_url
    user
  end

  def create_random_password
    return unless password.blank?

    alphabet = ('a'..'z').to_a + ('A'..'Z').to_a
    digits = ('0'..'9').to_a
    special_characters = %w[@ $ ! % * # ? &]

    password_components = [
      alphabet.sample,
      digits.sample,
      special_characters.sample
    ]

    all_characters = alphabet + digits + special_characters
    password_components += all_characters.sample(8)

    self.password = password_components.shuffle.join
    self.password_confirmation = password
  end

  def forgot_password_url(raw_token)
    forgot_password_url = URI::HTTPS.build(Rails.application.config.client_url.merge({ path: "/auth/forgot-password",
                                                                                        query: "reset_password_token=#{raw_token}" }))
    forgot_password_url.to_s
  end

  def unsubscribe_url
    unsubscribe_url = URI::HTTPS.build(Rails.application.config.client_url.merge({ path: "/emails/unsubscribe",
                                                                                    query: "unsubscribe_token=#{uuid}" }))
    unsubscribe_url.to_s
  end

  def self.invite_employee(params, current_user)
    emails = params[:email].split(",")
    emails.each do |email|
      user = ::User.invite!(
        { email: email, organisation_id: params[:organisation_id], skip_invitation: true, confirmed_at: DateTime.now,
          role: "organisation_employee", status: params[:active] == false ? :disabled : :active }, current_user
      )
      user.invitation_sent_at = DateTime.now
      raw_token = user.raw_invitation_token
      user_record = ::User.find_by(email: email.strip)
      unless user_record.active?
        organisation = ::Organisation.find(params[:organisation_id].to_i)
        ::Organisation.increment_counter(:users_count, organisation.id)
      end
      url = if Rails.env.development?
              URI::HTTP.build(Rails.application.config.host_url.merge({ path: "/users/edit_invite", query: "invitation_token=#{raw_token}" })).to_s
            else
              URI::HTTPS.build(Rails.application.config.host_url.merge({ path: "/users/edit_invite", query: "invitation_token=#{raw_token}" })).to_s
            end
      InviteOrganisationEmployeeJob.perform_later(user_record, url)
    end
  end

  def picture_url
    if profile_picture.attached?
      profile_picture_url
    else
      "defalut-user.svg"
    end
  end

  def deactivate(organisation_id)
    self.status = :disabled
    save(validate: false)
    Organisation.decrement_counter(:users_count, organisation_id)
  end

  def password_complexity
    return unless password.present? && !password.match(/^(?=.*[A-Za-z])(?=.*\d)(?=.*[$@!%*#?&]).{8,}$/)

    errors.add :password, "Password length min 8 charcter and include at least one alphabet, one special character, and one digit"
  end

  private

  def normalize_contact_details
    self.email = email.to_s.strip.presence
    self.phone_number = self.class.normalize_phone(phone_number)
  end

  def reset_channel_verification
    self.confirmed_at = nil if will_save_change_to_email?
    self.phone_verified_at = nil if will_save_change_to_phone_number?
  end

  def email_or_phone_present
    errors.add(:base, 'Email or phone number is required') if email.blank? && phone_number.blank?
  end

  def set_ct_role
    self.notify_for_new_consultation = true if notify_for_new_consultation.blank?
    return if ct_role.present?

    self.ct_role = ::Catalyst::Role.find_by(name: "Citizen")
    self.role = 'citizen'
  end

  def check_organisation_role_only_for_employee
    return unless ct_role&.name == ORGANISATION_EMPLOYEE_ROLE_NAME

    errors.add(:ct_role, "Organisation employee role is only allowed when organisation is present") if organisation_id.blank?
    errors
  end
end
