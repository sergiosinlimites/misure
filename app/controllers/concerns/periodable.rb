module Periodable
  extend ActiveSupport::Concern

  included do
    before_action :set_period
  end

  private
    def set_period
      period_key = params[:period].presence || Current.user&.default_period

      @period = if period_key == "current_month"
        Period.current_month_for(Current.family)
      elsif period_key == "last_month"
        Period.last_month_for(Current.family)
      elsif period_key == "custom"
        custom_period_from_params
      else
        Period.from_key(period_key)
      end
    rescue Period::InvalidKeyError, Date::Error, ActiveModel::ValidationError, ActionController::ParameterMissing
      @period = Period.last_30_days
    end

    def custom_period_from_params
      Period.custom(
        start_date: Date.iso8601(params.require(:start_date)),
        end_date: Date.iso8601(params.require(:end_date))
      )
    end
end
