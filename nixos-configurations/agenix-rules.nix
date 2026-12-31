let
  keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM+HdY4yK36CaemcVluXu9/7MZ7VZ9syTnVLz3FSqUkL nicball"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKZqZss9h6NxsmXc3kFA8UXlvaUsznvCkP0bttWdL/Ss nuc"
  ];
in

{
  "common/nicball-hashed-password.age".publicKeys = keys;
  "common/wireless-psk.age".publicKeys = keys;
  "common/clash.yaml.xz.age".publicKeys = keys;
  "nuc/secrets/aria2-rpc-secret.age".publicKeys = keys;
  "nuc/secrets/cloudflare-ddns.age".publicKeys = keys;
  "nuc/secrets/cloudflared.age".publicKeys = keys;
  "nuc/secrets/factorio-bot.env.age".publicKeys = keys;
  "nuc/secrets/miniflux.env.age".publicKeys = keys;
  "nuc/secrets/bitmagnet.yaml.age".publicKeys = keys;
  "nuc/secrets/pi-web.env.age".publicKeys = keys;
  "nuc/secrets/frp-ssh.yaml.age".publicKeys = keys;
  "nuc/secrets/transfersh.env.age".publicKeys = keys;
}
