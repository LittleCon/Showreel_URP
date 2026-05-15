using System.Collections;
using System.Collections.Generic;
using UnityEngine;

    public static class MeshUtility
    {
        public static Mesh CreatePlaneMesh(int size){
            var mesh = new Mesh();
           
            var sizePerGrid = 0.5f;
            var totalMeterSize = size * sizePerGrid;
            var gridCount = size * size;
            var triangleCount = gridCount * 2;

            var vOffset = - totalMeterSize * 0.5f;

            List<Vector3> vertices = new List<Vector3>();
            List<Vector2> uvs = new List<Vector2>();
            float uvStrip = 1f / size;
            for(var z = 0; z <= size;z ++){
                for(var x = 0; x <= size; x ++){
                    vertices.Add(new Vector3(vOffset + x * 0.5f,0,vOffset + z * 0.5f));
                    uvs.Add(new Vector2(x * uvStrip,z * uvStrip));
                }
            }
            mesh.SetVertices(vertices);
            mesh.SetUVs(0,uvs);

            int[] indices = new int[triangleCount * 3];

            for(var gridIndex = 0; gridIndex < gridCount ; gridIndex ++){
                var offset = gridIndex * 6;
                var vIndex = (gridIndex / size) * (size + 1) + (gridIndex % size);

                indices[offset] = vIndex;
                indices[offset + 1] = vIndex + size + 1;
                indices[offset + 2] = vIndex + 1;
                indices[offset + 3] = vIndex + 1; 
                indices[offset + 4] = vIndex + size + 1;
                indices[offset + 5] = vIndex + size + 2;
            }
            mesh.SetIndices(indices,MeshTopology.Triangles,0);
            mesh.UploadMeshData(false);
            return mesh;
        }


         public static Mesh CreateCube(float size){
            var mesh = new Mesh();
            List<Vector3> vertices = new List<Vector3>();
            float extent = size * 0.5f;

            vertices.Add(new Vector3(-extent,-extent,-extent));
            vertices.Add(new Vector3(extent,-extent,-extent));
            vertices.Add(new Vector3(extent,extent,-extent));
            vertices.Add(new Vector3(-extent,extent,-extent));
            
            vertices.Add(new Vector3(-extent,extent,extent));
            vertices.Add(new Vector3(extent,extent,extent));
            vertices.Add(new Vector3(extent,-extent,extent));
            vertices.Add(new Vector3(-extent,-extent,extent));

            int[] indices = new int[6*6];

            int[] triangles = {
                0, 2, 1, //face front
                0, 3, 2,
                2, 3, 4, //face top
                2, 4, 5,
                1, 2, 5, //face right
                1, 5, 6,
                0, 7, 4, //face left
                0, 4, 3,
                5, 4, 7, //face back
                5, 7, 6,
                0, 6, 7, //face bottom
                0, 1, 6
            };

            mesh.SetVertices(vertices);
            mesh.triangles = triangles;
            mesh.UploadMeshData(false);
            return mesh;
        }
         
         
        public static Mesh CreateQuadMesh(Vector2 size, Vector2Int gridNum)
        {
            Mesh mesh = new Mesh();
            Vector2 grid_size = size / (gridNum - Vector2.one);

            Vector3[] vertices = new Vector3[gridNum.x * gridNum.y];
            Vector2[] uvs = new Vector2[gridNum.x * gridNum.y];
            for (int i = 0; i < gridNum.x; i++)
            {
                for (int j = 0; j < gridNum.y; j++)
                {
                    float posx = grid_size.x * (i - gridNum.x / 2);
                    float posz = grid_size.y * (j - gridNum.y / 2);
                    Vector3 pos = new Vector3(posx, 0, posz);
                    Vector2 uv = new Vector2(i * 1.0f / (gridNum.x - 1), j * 1.0f / (gridNum.y - 1));
                    vertices[j * gridNum.x + i] = pos;
                    uvs[j * gridNum.x + i] = uv;
                }
            }
            mesh.vertices = vertices;

            int[] indexs = new int[(gridNum.x - 1) * (gridNum.y - 1) * 6];

            for (int i = 0; i < gridNum.x - 1; i++)
            {
                for (int j = 0; j < gridNum.y - 1; j++)
                {
                    int tri_index = (j * (gridNum.x - 1) + i);

                    indexs[tri_index * 6] = j * gridNum.x + i;
                    indexs[tri_index * 6 + 1] = (j + 1) * gridNum.x + i;
                    indexs[tri_index * 6 + 2] = (j + 1) * gridNum.x + i + 1;

                    indexs[tri_index * 6 + 3] = (j + 1) * gridNum.x + i + 1;
                    indexs[tri_index * 6 + 4] = j * gridNum.x + i + 1;
                    indexs[tri_index * 6 + 5] = j * gridNum.x + i;
                }
            }
            mesh.triangles = indexs;
            //mesh.uv = uvs;
            mesh.RecalculateNormals();


            return mesh;
        }
    }
