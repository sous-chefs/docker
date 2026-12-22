# frozen_string_literal: true

require 'spec_helper'
require_relative '../../../libraries/helpers_service'

describe 'docker_service forwarding' do
  step_into :docker_service, :docker_service_manager_execute
  platform 'ubuntu'

  before do
    allow_any_instance_of(DockerCookbook::DockerHelpers::Service).to receive(:installed_docker_version).and_return('24.0.0')
    allow_any_instance_of(DockerCookbook::DockerHelpers::Service).to receive(:docker_containerd).and_return(true)
    stub_command(%r{/sbin/sysctl}).and_return(false)
    stub_command(/ps -ef/).and_return(false)
    stub_command(/ps .*grep .CONTAINER/).and_return(false)
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:exist?).with('/proc/sys/net/ipv6/conf/all/forwarding').and_return(ipv6_available)
  end

  let(:ipv6_available) { true }

  context 'with default forwarding' do
    recipe do
      docker_service 'default' do
        service_manager 'execute'
        action :start
      end
    end

    it 'enables both protocols' do
      expect(chef_run).to run_execute('enable net.ipv4.conf.all.forwarding')
      expect(chef_run).to run_execute('enable net.ipv6.conf.all.forwarding')
    end

    context 'without the IPv6 sysctl' do
      let(:ipv6_available) { false }

      it 'starts Docker with IPv4 forwarding alone' do
        expect(chef_run).to run_execute('enable net.ipv4.conf.all.forwarding')
        expect(chef_run).not_to run_execute('enable net.ipv6.conf.all.forwarding')
        expect(chef_run).to run_execute('docker-wait-ready')
      end
    end
  end

  context 'with forwarding disabled' do
    recipe do
      docker_service 'default' do
        service_manager 'execute'
        ipv4_forward false
        ipv6_forward false
        action :restart
      end
    end

    it 'leaves both kernel settings alone' do
      expect(chef_run).not_to run_execute('enable net.ipv4.conf.all.forwarding')
      expect(chef_run).not_to run_execute('enable net.ipv6.conf.all.forwarding')
    end
  end
end
