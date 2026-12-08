class Appointment < ApplicationRecord
  belongs_to :service
  belongs_to :user
  belongs_to :provider

  enum :status, { pending: 0, confirmed: 1, cancelled: 2 }, default: :pending

  before_validation :set_provider_from_service

  validates :starts_at, presence: true
  validates :ends_at, presence: true
  validate :ends_after_starts
  validate :no_overlapping_appointment
  validate :not_own_service, on: :create

  def expired?
    pending? && starts_at.past?
  end

  def awaiting_response?
    pending? && !expired?
  end

  private

  def set_provider_from_service
    self.provider = service&.provider
  end

  def ends_after_starts
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, "deve ser depois do horário de início") if ends_at <= starts_at
  end

  def no_overlapping_appointment
    return if starts_at.blank? || ends_at.blank? || service.blank?

    provider = service.provider
    overlapping = Appointment
      .joins(:service)
      .where(services: { provider_id: provider.id })
      .where.not(id: id)
      .where.not(status: :cancelled)
      .where("starts_at < ? AND ends_at > ?", ends_at, starts_at)

    errors.add(:base, "Esse horário conflita com outro agendamento") if overlapping.exists?
  end

  def not_own_service
    return if provider.blank?

    errors.add(:base, "Você não pode agendar um serviço seu") if provider.user_id == user_id
  end
end