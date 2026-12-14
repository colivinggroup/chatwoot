class Messages::EmailTimestampFormatter
  TWELVE_HOUR_COUNTRIES = %w[GB US].freeze

  attr_reader :timezone

  def initialize(contact:, inbox_timezone:)
    attributes = contact.additional_attributes || {}
    country = country_code(attributes['country_code'].presence || attributes['country'].presence || contact.country_code)
    @timezone = recipient_timezone(contact, country) || Time.find_zone(inbox_timezone) || Time.zone
    @today = Time.current.in_time_zone(@timezone).to_date
    @clock_format = TWELVE_HOUR_COUNTRIES.include?(country) ? '%-I:%M %p' : '%H:%M'
  end

  def format(timestamp)
    local_time = timestamp.in_time_zone(timezone)
    clock_time = local_time.strftime(@clock_format)
    return clock_time if local_time.to_date == @today

    "#{format_day(local_time.to_date)} · #{clock_time}"
  end

  def date_separator(previous_timestamp, timestamp)
    date = timestamp.in_time_zone(timezone).to_date
    return if previous_timestamp.in_time_zone(timezone).to_date == date

    date == @today ? I18n.t('conversations.reply.today') : format_day(date)
  end

  private

  def format_day(date)
    I18n.l(date, format: '%-d %b')
  end

  def recipient_timezone(contact, country)
    Time.find_zone(contact.custom_attributes&.dig('timezone').to_s) ||
      Time.find_zone(contact.additional_attributes&.dig('timezone').to_s) ||
      timezone_from_country(country)
  end

  def country_code(country)
    normalized = country.to_s.strip.upcase
    case normalized
    when 'UK', 'GBR', 'UNITED KINGDOM', 'GREAT BRITAIN' then 'GB'
    when 'USA', 'UNITED STATES', 'UNITED STATES OF AMERICA' then 'US'
    else normalized
    end
  end

  def timezone_from_country(country)
    identifiers = TZInfo::Country.get(country).zone_identifiers
    Time.find_zone(identifiers.first) if identifiers.one?
  rescue TZInfo::InvalidCountryCode
    nil
  end
end
