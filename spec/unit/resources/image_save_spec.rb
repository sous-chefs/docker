# frozen_string_literal: true

require 'spec_helper'
require 'docker'

describe 'docker_image save' do
  step_into :docker_image
  platform 'ubuntu'

  recipe do
    docker_image 'app' do
      tag 'stable'
      destination '/stable.tar'
      action :save
    end

    docker_image 'latest only' do
      repo 'app'
      tag 'latest'
      destination '/latest.tar'
      action :save
    end

    docker_image 'all tags' do
      repo 'app'
      destination '/all.tar'
      action :save
    end
  end

  it 'exports an explicit tag and preserves whole-repository exports when omitted' do
    expect(Docker::Image).to receive(:save).with('app:stable', '/stable.tar', anything)
    expect(Docker::Image).to receive(:save).with('app:latest', '/latest.tar', anything)
    expect(Docker::Image).to receive(:save).with('app', '/all.tar', anything)
    chef_run
  end
end
