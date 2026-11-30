class LedgerEventsController < ApplicationController
  def index
    events = LedgerEventFeed.new(
      user: Current.user,
      after: params[:after],
      event_type: params[:event_type],
      stream_type: params[:stream_type]
    ).records

    render json: events.as_json(
      only: [ :id, :stream_id, :stream_type, :event_type, :payload, :sequence, :created_at ]
    )
  end
end
