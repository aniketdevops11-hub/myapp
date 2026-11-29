import os
from flask import Flask
app = Flask(__name__)

@app.route("/")
def home():
    return "Hello DevOps v3!"

app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 5000)))
