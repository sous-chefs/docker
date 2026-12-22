# frozen_string_literal: true

require 'spec_helper'
require 'docker'

describe 'docker_network' do
  step_into :docker_network
  platform 'ubuntu'

  let(:connection) { Docker::Connection.new('tcp://test.invalid:2375', {}) }
  let(:network) do
    info = {
      'Id' => 'test',
      'Driver' => 'bridge',
      'Options' => {},
      'Internal' => false,
      'EnableIPv6' => false,
      'IPAM' => { 'Driver' => 'custom', 'Config' => [] },
      'Containers' => { 'a' * 64 => { 'Name' => 'web' } },
    }
    Docker::Network.new(connection, info)
  end

  before do
    allow(Docker::Network).to receive(:get).and_return(network)
    expect(network).not_to receive(:delete)
  end

  context 'with a gateway outside the subnet' do
    recipe do
      docker_network 'test' do
        subnet '192.168.0.0/24'
        gateway '192.168.1.1'
      end
    end

    it 'rejects invalid settings before deleting the network' do
      expect { chef_run }.to raise_error(/no matching subnet for gateway/)
    end
  end

  context 'with a custom IPAM driver and no subnet' do
    recipe do
      docker_network 'test' do
        host 'tcp://test.invalid:2375'
        ipam_driver 'custom'
      end
    end

    it 'creates the network on the configured host' do
      expect(Docker::Network).to receive(:get).with('test', {}, have_attributes(url: 'tcp://test.invalid:2375')).and_raise(Docker::Error::NotFoundError)
      expect(Docker::Network).to receive(:create).with('test', { 'IPAM' => { 'Driver' => 'custom' } }, have_attributes(url: 'tcp://test.invalid:2375'))
      chef_run
    end

    it 'keeps a matching network' do
      expect(Docker::Network).not_to receive(:create)
      chef_run
    end
  end

  context 'when connecting an existing container by name' do
    recipe do
      docker_network 'test' do
        container 'web'
        action :connect
      end
    end

    it 'keeps name matching for existing recipes' do
      expect(network).not_to receive(:connect)
      chef_run
    end
  end

  context 'when connecting an existing container by ID' do
    recipe do
      docker_network 'test' do
        container 'a' * 64
        action :connect
      end
    end

    it 'leaves the existing attachment alone' do
      expect(network).not_to receive(:connect)
      chef_run
    end
  end

  context 'when disconnecting by ID' do
    recipe do
      docker_network 'test' do
        container 'a' * 64
        action :disconnect
      end
    end

    it 'disconnects the matching endpoint' do
      expect(network).to receive(:disconnect).with('a' * 64)
      chef_run
    end
  end
end
