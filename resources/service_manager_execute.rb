# frozen_string_literal: true

unified_mode true
use '_partial/_base'
use '_partial/_service_base'

resource_name :docker_service_manager_execute
provides :docker_service_manager_execute

# Start the service
action :start do
  # enable ipv4 forwarding
  execute 'enable net.ipv4.conf.all.forwarding' do
    command '/sbin/sysctl net.ipv4.conf.all.forwarding=1'
    not_if '/sbin/sysctl -q -n net.ipv4.conf.all.forwarding | grep ^1$'
    action :run
  end if new_resource.ipv4_forward

  # enable ipv6 forwarding
  execute 'enable net.ipv6.conf.all.forwarding' do
    command '/sbin/sysctl net.ipv6.conf.all.forwarding=1'
    not_if '/sbin/sysctl -q -n net.ipv6.conf.all.forwarding | grep ^1$'
    action :run
  end if new_resource.ipv6_forward && ::File.exist?('/proc/sys/net/ipv6/conf/all/forwarding')

  # Go doesn't support detaching processes natively, so we have
  # to manually fork it from the shell with &
  # https://github.com/docker/docker/issues/2758
  bash "start docker #{new_resource.name}" do
    code "#{docker_daemon_cmd} >> #{new_resource.logfile} 2>&1 &"
    environment 'HTTP_PROXY' => new_resource.http_proxy,
                'HTTPS_PROXY' => new_resource.https_proxy,
                'NO_PROXY' => new_resource.no_proxy,
                'TMPDIR' => new_resource.tmpdir
    not_if "ps -ef | grep -v grep | grep #{Shellwords.escape(docker_daemon_cmd)}"
    action :run
  end

  create_docker_wait_ready

  execute 'docker-wait-ready' do
    command "#{libexec_dir}/#{docker_name}-wait-ready"
  end
end

action :stop do
  execute "stop docker #{new_resource.name}" do
    command "kill `cat #{new_resource.pidfile}` && while [ -e #{new_resource.pidfile} ]; do sleep 1; done"
    timeout 10
    only_if "#{docker_cmd} ps | head -n 1 | grep ^CONTAINER"
  end
end

action :restart do
  action_stop
  action_start
end
