# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/helpers_container'

describe DockerCookbook::DockerHelpers::Container do
  include DockerCookbook::DockerHelpers::Container

  it 'reads the all-GPUs selection after a Docker inspect round trip' do
    request = gpu_device_request('all', 'nvidia')
    expect(request['Count']).to eq(-1)
    expect(gpu_selection(request.merge('DeviceIDs' => nil))).to eq('all')
  end

  it 'preserves specific GPU IDs and the driver on the next converge' do
    request = gpu_device_request('device=0,2', 'custom')
    expect(request).to eq('Driver' => 'custom', 'Capabilities' => [['gpu']], 'DeviceIDs' => %w(0 2))
    expect(gpu_selection(request.merge('Count' => 0))).to eq('device=0,2')
  end
end
