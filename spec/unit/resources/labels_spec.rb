# frozen_string_literal: true

require 'spec_helper'
require 'docker'

describe 'Docker resource labels' do
  step_into :docker_network, :docker_volume
  platform 'ubuntu'

  recipe do
    docker_network 'shared' do
      driver 'overlay'
      attachable true
      labels 'team' => 'web'
    end

    docker_volume 'data' do
      labels 'team' => 'web'
    end
  end

  it 'passes labels and attachability to Docker when creating resources' do
    allow(Docker::Network).to receive(:get).and_raise(Docker::Error::NotFoundError)
    allow(Docker::Volume).to receive(:get).and_raise(Docker::Error::NotFoundError)
    expect(Docker::Network).to receive(:create).with('shared', { 'Driver' => 'overlay', 'Attachable' => true, 'Labels' => { 'team' => 'web' } }, anything)
    expect(Docker::Volume).to receive(:create).with('data', { 'Labels' => { 'team' => 'web' } }, anything)
    chef_run
  end

  it 'preserves a matching network and existing volume data' do
    network = Docker::Network.new(Docker.connection,
                                  'Id' => 'shared', 'Driver' => 'overlay', 'Options' => {},
                                  'IPAM' => { 'Driver' => 'default' }, 'Internal' => false, 'EnableIPv6' => false,
                                  'Attachable' => true, 'Labels' => { 'team' => 'web' })
    allow(Docker::Network).to receive(:get).and_return(network)
    allow(Docker::Volume).to receive(:get).and_return(Docker::Volume.new(Docker.connection, 'Name' => 'data'))
    expect(network).not_to receive(:delete)
    expect(Docker::Network).not_to receive(:create)
    expect(Docker::Volume).not_to receive(:create)
    chef_run
  end
end

describe 'Docker network options' do
  step_into :docker_network
  platform 'ubuntu'

  context 'with an invalid label' do
    recipe do
      docker_network 'existing' do
        labels 'revision' => 2
      end
    end

    it 'rejects the labels before touching the network' do
      expect(Docker::Network).not_to receive(:get)
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /string keys and values/)
    end
  end

  context 'with explicit false and empty labels' do
    recipe do
      docker_network 'private' do
        attachable false
        labels({})
      end
    end

    it 'preserves both explicit values' do
      allow(Docker::Network).to receive(:get).and_raise(Docker::Error::NotFoundError)
      expect(Docker::Network).to receive(:create).with('private', { 'Attachable' => false, 'Labels' => {} }, anything)
      chef_run
    end
  end
end
