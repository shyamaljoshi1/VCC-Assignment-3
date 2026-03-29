from flask import Flask, render_template, request, jsonify
import threading
import time

app = Flask(__name__)

def heavy_computation():
    time.sleep(5)  
    print("Computation finished!")

@app.route('/')
def index():
    return '''
        <html>
        <head>
            <script>
                function startComputation() {
                    fetch('/compute', {method: 'POST'})
                        .then(response => response.json())
                        .then(data => alert(data.message));
                }
            </script>
        </head>
        <body>
            <h1>Complex Computation App</h1>
            <p>Click the button to start computation in the background.</p>
            <button onclick="startComputation()">Start computation</button>
        </body>
        </html>
    '''

@app.route('/compute', methods=['POST'])
def compute():
    thread = threading.Thread(target=heavy_computation)
    thread.start()
    return jsonify({'message': 'Computation started in background!'})

if __name__ == '__main__':
    app.run(debug=True)
