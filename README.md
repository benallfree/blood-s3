# s3

A client for S3 and services with the same API, for Blood 0.0.25: whole and multipart uploads, reads, ranges, copies, deletes, lists and presigned addresses. Requests are signed with AWS Signature Version 4.

HTTPS goes through Blood's own TLS and cryptography, which its authors mark as unaudited and not for production.

## Install

Blood asks you to approve what the package's own dependencies may use. Add this to your `package.blood` first:

```blood
grants: [
    Grant { via: ["s3", "http"], caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
    Grant { via: ["s3", "http", "schedule"], caps: [.Clock] }
    Grant { via: ["s3", "http", "tls"], caps: [.Fs] }
    Grant { via: ["s3", "http", "tls.io"], caps: [.Fs, .Net] }
]
```

Then install it from the command line or by hand.

### Command line

```bash
blood pkg add github:benallfree/blood-s3@v0.1.1 --name s3 --caps Clock,Fs,Net,Process,Random,Scheduler
```

This adds the package to `package.blood` and records the exact commit in `package.lock`.

### By hand

Add this to `package.blood`, next to the `grants`:

```blood
deps: [
    Dep {
        name: "s3"
        source: .Git {
            url: "https://github.com/benallfree/blood-s3.git"
            tag: "v0.1.1"
        }
        caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]
    }
]
```

Then run `blood pkg lock`.

## Use

```blood
// Where the objects are, and the keys to sign with.
let bucket = s3.Bucket {
    name: "backups"
    zone: "us-east-1"
    endpoint: "https://s3.us-east-1.amazonaws.com"
    access_key: std.os.env("AWS_ACCESS_KEY_ID")?
    secret_key: std.os.env("AWS_SECRET_ACCESS_KEY")?
}

// Upload an object.
let options = s3.PutOptions { content_type: "text/plain" }
s3.put(bucket, "a/b.txt", b"hello", options)?

// Read it back.
let data = s3.get(bucket, "a/b.txt")?

// List the objects whose names start with "a/".
for object in s3.list(bucket, "a/")? {
    std.sys.Stdio.eprintln("${object.key} ${object.size}")
}
```

Functions need `std.sys.Clock` and `http.Client`, and the program chooses the client:

- `http.Client.Host` allows HTTPS only.
- For a service on this machine, provide `http.ClientFetch(http.ClientFetchConfig { allow_http: true, allow_private_ips: true })` and set `path_style` on the bucket.
- For retries, add Blood's `http.Client.Retry` layer. This package sends each request once.

`put` and `put_file` upload in parts from `part_size` (8 MiB), and use larger parts for data that would need more than 10,000. `Upload` sends each part as you give it, for data that is made while it is sent. `Failed` has the HTTP status, the service's code and its message, and `is_missing` says whether the object isn't there.

Reads hold the whole object in memory, up to 4 GiB; use `get_range` for larger ones. Parts go up one after another.

## Test

```bash
blood test
```

```bash
tests/minio.sh
```

The second starts a MinIO server on 127.0.0.1 with made-up keys, runs the live tests and stops the server. It needs `minio` and the `aws` command.

```bash
AWS_PROFILE=PROFILE tests/aws.sh BUCKET REGION
```

This runs the live tests against an AWS bucket over HTTPS. Its objects go under a new prefix in `blood-s3-test/`, and it removes them at the end. The script lists the permissions that the keys need.

It has been tested with MinIO over `http://`, not with AWS or over HTTPS.

## License

[MIT](LICENSE). The signing and request code began in a Blood port of [PocketOne](https://github.com/pocketonehq/pocketone), and parts of it come from PocketBase, also under the MIT License; see [NOTICE](NOTICE).
