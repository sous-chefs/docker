# frozen_string_literal: true

require 'spec_helper'
require 'docker'

describe 'docker_container create options' do
  step_into :docker_container
  platform 'ubuntu'

  recipe do
    docker_container 'worker' do
      repo 'busybox'
      network_mode 'container:sidecar'
      ulimits %w(nofile=1024 nproc=10:20)
      action :create
    end
  end

  it 'shares the other network namespace without an endpoint and sends both limits' do
    allow(Docker::Container).to receive(:get).with('worker', {}, anything).and_raise(Docker::Error::NotFoundError)
    allow(Docker::Container).to receive(:get).with('sidecar', {}, anything).and_return(double(id: 'abc'))
    expect(Docker::Container).to receive(:create) do |config, _connection|
      expect(config).not_to have_key('NetworkingConfig')
      expect(config['HostConfig']['NetworkMode']).to eq('container:abc')
      limits = [
        { 'Name' => 'nofile', 'Soft' => 1024, 'Hard' => 1024 },
        { 'Name' => 'nproc', 'Soft' => 10, 'Hard' => 20 },
      ]
      expect(config['HostConfig']['Ulimits']).to eq(limits)
    end
    chef_run
  end

  it 'recognises the resolved container ID and expanded limits on the next converge' do
    worker = Docker::Container.allocate
    allow(worker).to receive(:info).and_return(
      'Config' => { 'Image' => 'busybox:latest' },
      'HostConfig' => {
        'NetworkMode' => 'container:abc',
        'RestartPolicy' => { 'Name' => 'no', 'MaximumRetryCount' => 0 },
        'ReadonlyRootfs' => false,
        'Ulimits' => [
          { 'Name' => 'nofile', 'Soft' => 1024, 'Hard' => 1024 },
          { 'Name' => 'nproc', 'Soft' => 10, 'Hard' => 20 },
        ],
      }
    )
    allow(Docker::Container).to receive(:get).with('worker', {}, anything).and_return(worker)
    allow(Docker::Container).to receive(:get).with('sidecar', {}, anything).and_return(double(id: 'abc'))
    allow(Docker::Image).to receive(:get).and_raise(Docker::Error::NotFoundError)
    allow(Docker).to receive(:info).and_return({})
    expect(worker).not_to receive(:delete)
    expect(Docker::Container).not_to receive(:create)
    chef_run
  end
end
